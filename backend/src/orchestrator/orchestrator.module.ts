import { Module, Global } from '@nestjs/common';
import { OrchestratorService } from './orchestrator.service';
import { RuleEngineService } from './rule-engine/rule-engine.service';
import { IntentEngineService } from './intent-engine/intent-engine.service';
import { ContextManagerService } from './context-manager/context-manager.service';
import { PlannerService } from './planner/planner.service';
import { ModelRouterService } from './model-router/model-router.service';
import { ToolExecutionService } from './tool-execution/tool-execution.service';
import { VerificationEngineService } from './verification-engine/verification-engine.service';

@Global()
@Module({
  providers: [
    OrchestratorService,
    RuleEngineService,
    IntentEngineService,
    ContextManagerService,
    PlannerService,
    ModelRouterService,
    ToolExecutionService,
    VerificationEngineService,
  ],
  exports: [OrchestratorService], // Only OrchestratorService is exposed externally
})
export class OrchestratorModule {}
