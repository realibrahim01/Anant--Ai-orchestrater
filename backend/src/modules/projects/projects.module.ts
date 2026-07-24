import { Injectable, NotFoundException, ForbiddenException } from '@nestjs/common';
import { IsString, IsOptional } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';
import { Controller, Get, Post, Body, Param, UseGuards, Request, HttpCode, HttpStatus } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaService } from '../../prisma/prisma.service';
import { Module } from '@nestjs/common';

// ─── DTO ──────────────────────────────────────────────────────────────────────

export class CreateProjectDto {
  @ApiProperty() @IsString() name: string;
  @ApiProperty({ required: false }) @IsOptional() @IsString() workspace_path?: string;
  @ApiProperty({ required: false }) @IsOptional() @IsString() git_remote?: string;
}

// ─── Service ──────────────────────────────────────────────────────────────────

@Injectable()
export class ProjectsService {
  constructor(private readonly prisma: PrismaService) {}

  async findAll(userId: string) {
    const projects = await this.prisma.project.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      include: { _count: { select: { tasks: true } } },
    });
    return projects.map((p) => ({
      id: p.id,
      name: p.name,
      workspace_path: p.workspacePath,
      git_remote: p.gitRemote,
      created_at: p.createdAt.toISOString(),
      task_count: p._count.tasks,
    }));
  }

  async findOne(userId: string, id: string) {
    const project = await this.prisma.project.findFirst({
      where: { id, userId },
      include: { _count: { select: { tasks: true } } },
    });
    if (!project) throw new NotFoundException('Project not found');
    return {
      id: project.id,
      name: project.name,
      workspace_path: project.workspacePath,
      git_remote: project.gitRemote,
      created_at: project.createdAt.toISOString(),
      task_count: project._count.tasks,
    };
  }

  async create(userId: string, dto: CreateProjectDto) {
    const project = await this.prisma.project.create({
      data: {
        userId,
        name: dto.name,
        workspacePath: dto.workspace_path,
        gitRemote: dto.git_remote,
      },
    });
    return {
      id: project.id,
      name: project.name,
      workspace_path: project.workspacePath,
      git_remote: project.gitRemote,
      created_at: project.createdAt.toISOString(),
      task_count: 0,
    };
  }
}

// ─── Controller ───────────────────────────────────────────────────────────────

@ApiTags('projects')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('projects')
export class ProjectsController {
  constructor(private readonly service: ProjectsService) {}

  @Get()
  @ApiOperation({ summary: 'List all projects for authenticated user' })
  findAll(@Request() req) { return this.service.findAll(req.user.id); }

  @Post()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a new project' })
  create(@Request() req, @Body() dto: CreateProjectDto) { return this.service.create(req.user.id, dto); }

  @Get(':id')
  @ApiOperation({ summary: 'Get project by ID' })
  findOne(@Request() req, @Param('id') id: string) { return this.service.findOne(req.user.id, id); }
}

// ─── Module ───────────────────────────────────────────────────────────────────

@Module({ providers: [ProjectsService], controllers: [ProjectsController], exports: [ProjectsService] })
export class ProjectsModule {}
