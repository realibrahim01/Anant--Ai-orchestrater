import { Injectable, Module, Controller, Get, Delete, Param, Query, UseGuards, Request } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaService } from '../../prisma/prisma.service';

// ─── Service ──────────────────────────────────────────────────────────────────

@Injectable()
export class MemoryService {
  constructor(private readonly prisma: PrismaService) {}

  async findAll(userId: string, query?: string) {
    // For MVP, we do a simple text search if query is provided,
    // otherwise return recent memory entries.
    // Full RAG with pgvector would happen in the memory-layer of the orchestrator.
    const entries = await this.prisma.memoryEntry.findMany({
      where: {
        userId,
        ...(query ? {
          OR: [
            { summary: { contains: query, mode: 'insensitive' } },
            { tags: { has: query } },
          ],
        } : {}),
      },
      orderBy: { lastReferencedAt: 'desc' },
      take: 50,
    });

    return entries.map(e => ({
      id: e.id,
      summary: e.summary,
      project_id: e.projectId,
      source_task_id: e.sourceTaskId,
      created_at: e.createdAt.toISOString(),
      last_referenced_at: e.lastReferencedAt.toISOString(),
      tags: e.tags,
      relevance_score: e.relevanceScore,
    }));
  }

  async delete(userId: string, id: string) {
    await this.prisma.memoryEntry.deleteMany({
      where: { id, userId },
    });
  }
}

// ─── Controller ───────────────────────────────────────────────────────────────

@ApiTags('memory')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('memory')
export class MemoryController {
  constructor(private readonly service: MemoryService) {}

  @Get()
  @ApiOperation({ summary: 'List or search long-term memory entries' })
  @ApiQuery({ name: 'q', required: false, description: 'Search query' })
  findAll(@Request() req, @Query('q') q?: string) {
    return this.service.findAll(req.user.id, q);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete a memory entry' })
  delete(@Request() req, @Param('id') id: string) {
    return this.service.delete(req.user.id, id);
  }
}

// ─── Module ───────────────────────────────────────────────────────────────────

@Module({ providers: [MemoryService], controllers: [MemoryController], exports: [MemoryService] })
export class MemoryModule {}
