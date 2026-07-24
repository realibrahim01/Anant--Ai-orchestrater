import { Injectable, NotFoundException, ForbiddenException } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { OrchestratorService } from '../../orchestrator/orchestrator.service';
import { CreateTaskDto } from './dto/task.dto';
import { Task, TaskStep } from '@prisma/client';

type TaskWithSteps = Task & { steps: TaskStep[] };

@Injectable()
export class TasksService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly orchestrator: OrchestratorService,
  ) {}

  // ── Submit new task → fires orchestrator ──────────────────────────────────

  async submit(userId: string, dto: CreateTaskDto): Promise<TaskWithSteps> {
    // Verify project belongs to user
    const project = await this.prisma.project.findFirst({
      where: { id: dto.project_id, userId },
    });
    if (!project) throw new ForbiddenException('Project not found or not yours');

    // Create the task record
    const task = await this.prisma.task.create({
      data: {
        projectId: dto.project_id,
        userId,
        requestText: dto.request_text,
        status: 'CREATED',
      },
      include: { steps: true },
    });

    // Fire orchestrator asynchronously (non-blocking)
    // The orchestrator writes stage updates to DB + emits WS events
    setImmediate(() => {
      this.orchestrator.run(task.id).catch((err) => {
        console.error(`[Orchestrator] Task ${task.id} failed:`, err);
      });
    });

    return task;
  }

  // ── Get single task ───────────────────────────────────────────────────────

  async findOne(userId: string, taskId: string): Promise<TaskWithSteps> {
    const task = await this.prisma.task.findFirst({
      where: { id: taskId, userId },
      include: { steps: { orderBy: { createdAt: 'asc' } } },
    });
    if (!task) throw new NotFoundException('Task not found');
    return task;
  }

  // ── List tasks (optionally by project) ────────────────────────────────────

  async findAll(userId: string, projectId?: string): Promise<TaskWithSteps[]> {
    return this.prisma.task.findMany({
      where: { userId, ...(projectId ? { projectId } : {}) },
      include: { steps: { orderBy: { createdAt: 'asc' } } },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  // ── Get task artifacts ────────────────────────────────────────────────────

  async getArtifacts(userId: string, taskId: string): Promise<object[]> {
    const task = await this.findOne(userId, taskId);
    // Artifacts are stored in step execution results
    const artifacts: object[] = [];
    for (const step of task.steps) {
      const result = step.executionResultJson as Record<string, unknown>;
      if (result?.artifacts) {
        artifacts.push(...(result.artifacts as object[]));
      }
    }
    return artifacts;
  }
}
