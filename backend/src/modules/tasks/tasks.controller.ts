import {
  Controller, Get, Post, Body, Param, Query,
  UseGuards, Request, HttpCode, HttpStatus,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { TasksService } from './tasks.service';
import { CreateTaskDto } from './dto/task.dto';

@ApiTags('tasks')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('tasks')
export class TasksController {
  constructor(private readonly tasksService: TasksService) {}

  @Post()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Submit a new task — fires orchestrator pipeline' })
  submit(@Request() req, @Body() dto: CreateTaskDto) {
    return this.tasksService.submit(req.user.id, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List tasks (optionally filtered by project)' })
  @ApiQuery({ name: 'project_id', required: false })
  findAll(@Request() req, @Query('project_id') projectId?: string) {
    return this.tasksService.findAll(req.user.id, projectId);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get task by ID with all steps' })
  findOne(@Request() req, @Param('id') id: string) {
    return this.tasksService.findOne(req.user.id, id);
  }

  @Get(':id/artifacts')
  @ApiOperation({ summary: 'Get artifacts produced by a task' })
  getArtifacts(@Request() req, @Param('id') id: string) {
    return this.tasksService.getArtifacts(req.user.id, id);
  }
}
