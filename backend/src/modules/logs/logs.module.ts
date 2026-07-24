import { Injectable, Module, Controller, Get, Param, UseGuards, Request, ForbiddenException } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaService } from '../../prisma/prisma.service';

// ─── Service ──────────────────────────────────────────────────────────────────

@Injectable()
export class LogsService {
  constructor(private readonly prisma: PrismaService) {}

  async getTaskLogs(userId: string, taskId: string) {
    // Verify task belongs to user
    const task = await this.prisma.task.findFirst({
      where: { id: taskId, userId },
    });
    if (!task) throw new ForbiddenException('Task not found or not yours');

    const logs = await this.prisma.log.findMany({
      where: { taskId },
      orderBy: { createdAt: 'asc' },
    });

    return logs.map(l => ({
      id: l.id,
      task_id: l.taskId,
      stage: l.stage,
      payload_json: l.payloadJson,
      created_at: l.createdAt.toISOString(),
    }));
  }
}

// ─── Controller ───────────────────────────────────────────────────────────────

@ApiTags('logs')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('logs')
export class LogsController {
  constructor(private readonly service: LogsService) {}

  @Get(':taskId')
  @ApiOperation({ summary: 'Get execution logs for a specific task' })
  getTaskLogs(@Request() req, @Param('taskId') taskId: string) {
    return this.service.getTaskLogs(req.user.id, taskId);
  }
}

// ─── Module ───────────────────────────────────────────────────────────────────

@Module({ providers: [LogsService], controllers: [LogsController], exports: [LogsService] })
export class LogsModule {}
