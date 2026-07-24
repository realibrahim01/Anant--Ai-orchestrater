import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { TasksGateway } from '../gateway/tasks.gateway';
import { RuleEngineService } from './rule-engine/rule-engine.service';
import { IntentEngineService } from './intent-engine/intent-engine.service';
import { ContextManagerService } from './context-manager/context-manager.service';
import { PlannerService } from './planner/planner.service';
import { ModelRouterService } from './model-router/model-router.service';
import { ToolExecutionService } from './tool-execution/tool-execution.service';
import { VerificationEngineService } from './verification-engine/verification-engine.service';
import { EventLoggerService } from '../logging/event-logger.service';
import { TaskStatus } from '@prisma/client';

@Injectable()
export class OrchestratorService {
  private readonly logger = new Logger(OrchestratorService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly gateway: TasksGateway,
    private readonly ruleEngine: RuleEngineService,
    private readonly intentEngine: IntentEngineService,
    private readonly contextManager: ContextManagerService,
    private readonly planner: PlannerService,
    private readonly modelRouter: ModelRouterService,
    private readonly toolExecution: ToolExecutionService,
    private readonly verificationEngine: VerificationEngineService,
    private readonly eventLogger: EventLoggerService,
  ) {}

  /**
   * The core Executive Orchestrator loop (State Machine).
   * Executes the pipeline phases defined in §5 of the architecture.
   */
  async run(taskId: string) {
    let task = await this.prisma.task.findUnique({ where: { id: taskId } });
    if (!task) return;

    try {
      // 1. RULE_CHECK
      task = await this._transitionTo(taskId, 'RULE_CHECK');
      const matchedRules = await this.ruleEngine.evaluateRules(taskId, task.userId, task.requestText);
      if (matchedRules.length > 0) {
        // Handled by rules
        await this._transitionTo(taskId, 'DONE', 'Handled by deterministic rules');
        return;
      }

      // 2. INTENT
      task = await this._transitionTo(taskId, 'INTENT');
      const intent = await this.intentEngine.detectIntent(task.requestText);
      await this.prisma.task.update({ where: { id: taskId }, data: { domain: intent.domain } });

      // 3. CONTEXT & 4. MEMORY
      task = await this._transitionTo(taskId, 'CONTEXT');
      const context = await this.contextManager.gatherContext(task.projectId);
      
      task = await this._transitionTo(taskId, 'MEMORY');
      // memory retrieval logic (stubbed for MVP)
      const memory = [];

      // 5. PLAN
      task = await this._transitionTo(taskId, 'PLAN');
      const plan = await this.planner.generatePlan(taskId, task.requestText, context, memory);

      // Create steps in DB based on plan
      for (const stepPlan of plan.steps) {
        await this.prisma.taskStep.create({
          data: {
            taskId,
            skillName: stepPlan.skill,
            description: stepPlan.description,
          },
        });
      }

      // Re-fetch with steps
      task = (await this.prisma.task.findUnique({ where: { id: taskId }, include: { steps: true } })) as any;
      const steps = (task as any).steps;

      // Execute each step
      for (const step of steps) {
        let retries = 0;
        const maxRetries = parseInt(process.env.ORCHESTRATOR_MAX_RETRIES ?? '3', 10);
        let verified = false;

        while (!verified && retries < maxRetries) {
          // 6. SKILL_SELECT & 7. ROUTE
          await this._transitionTo(taskId, 'ROUTE', `Routing model for step: ${step.description}`, step);
          const llmOutput = await this.modelRouter.routeAndExecute(step, context);

          // 8. EXECUTE
          await this._transitionTo(taskId, 'EXECUTE', `Executing tool: ${step.skillName}`, step);
          const execResult = await this.toolExecution.execute(step, llmOutput);

          // 9. VERIFY
          await this._transitionTo(taskId, 'VERIFY', `Verifying step: ${step.description}`, step);
          const verification = await this.verificationEngine.verify(step, execResult);

          await this.prisma.taskStep.update({
            where: { id: step.id },
            data: {
              paramsJson: llmOutput.params_generated,
              executionResultJson: execResult,
              verificationVerdict: verification.verdict,
              evidence: verification.evidence,
              retryCount: retries,
            },
          });

          if (verification.verdict === 'PASS') {
            verified = true;
          } else {
            retries++;
            if (retries < maxRetries) {
              this.logger.warn(`Verification failed for step ${step.id}, retrying (${retries}/${maxRetries})`);
              // Replanning would occur here in full implementation
            }
          }
        }

        if (!verified) {
          await this._transitionTo(taskId, 'FAILED', `Verification failed for step: ${step.description}`);
          return;
        }
      }

      // 10. DONE
      await this._transitionTo(taskId, 'DONE', 'All steps completed successfully');
    } catch (error) {
      this.logger.error(`Task ${taskId} failed:`, error);
      await this._transitionTo(taskId, 'FAILED', `Error: ${error.message}`);
    }
  }

  // ─── Helper to update DB state, emit WS event, and log ──────────────────

  private async _transitionTo(taskId: string, stage: TaskStatus, message?: string, step?: any) {
    const isTerminal = stage === 'DONE' || stage === 'FAILED';
    const data: any = { status: stage };
    if (isTerminal) data.completedAt = new Date();

    const task = await this.prisma.task.update({
      where: { id: taskId },
      data,
    });

    const payload = {
      task_id: taskId,
      stage,
      message,
      step,
      timestamp: new Date().toISOString(),
    };

    // 1. Emit to WebSocket
    this.gateway.emitTaskStageEvent(taskId, payload);

    // 2. Log event
    await this.eventLogger.logEvent(taskId, stage, payload);

    return task;
  }
}
