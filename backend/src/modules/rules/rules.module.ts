import { Injectable, Module, Controller, Get, Post, Patch, Delete, Body, Param, UseGuards, Request } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaService } from '../../prisma/prisma.service';
import { IsString, IsBoolean, IsNumber, IsOptional, IsObject } from 'class-validator';

// ─── DTO ──────────────────────────────────────────────────────────────────────

export class CreateRuleDto {
  @IsString() name: string;
  @IsString() @IsOptional() description?: string;
  @IsObject() trigger_json: object;
  @IsObject() action_json: object;
  @IsNumber() @IsOptional() priority?: number;
  @IsBoolean() @IsOptional() enabled?: boolean;
}

export class UpdateRuleDto {
  @IsString() @IsOptional() name?: string;
  @IsString() @IsOptional() description?: string;
  @IsObject() @IsOptional() trigger_json?: object;
  @IsObject() @IsOptional() action_json?: object;
  @IsNumber() @IsOptional() priority?: number;
  @IsBoolean() @IsOptional() enabled?: boolean;
}

// ─── Service ──────────────────────────────────────────────────────────────────

@Injectable()
export class RulesService {
  constructor(private readonly prisma: PrismaService) {}

  async findAll(userId: string) {
    const rules = await this.prisma.rule.findMany({
      where: { userId },
      orderBy: { priority: 'asc' },
    });
    return rules.map(this.mapToResponse);
  }

  async create(userId: string, dto: CreateRuleDto) {
    const rule = await this.prisma.rule.create({
      data: {
        userId,
        name: dto.name,
        description: dto.description,
        triggerJson: dto.trigger_json,
        actionJson: dto.action_json,
        priority: dto.priority ?? 5,
        enabled: dto.enabled ?? true,
      },
    });
    return this.mapToResponse(rule);
  }

  async update(userId: string, id: string, dto: UpdateRuleDto) {
    const data: any = {};
    if (dto.name !== undefined) data.name = dto.name;
    if (dto.description !== undefined) data.description = dto.description;
    if (dto.trigger_json !== undefined) data.triggerJson = dto.trigger_json;
    if (dto.action_json !== undefined) data.actionJson = dto.action_json;
    if (dto.priority !== undefined) data.priority = dto.priority;
    if (dto.enabled !== undefined) data.enabled = dto.enabled;

    const rule = await this.prisma.rule.updateMany({
      where: { id, userId },
      data,
    });
    
    const updated = await this.prisma.rule.findUnique({ where: { id } });
    return updated ? this.mapToResponse(updated) : null;
  }

  async delete(userId: string, id: string) {
    await this.prisma.rule.deleteMany({
      where: { id, userId },
    });
  }

  private mapToResponse(rule: any) {
    return {
      id: rule.id,
      name: rule.name,
      description: rule.description,
      trigger_json: rule.triggerJson,
      action_json: rule.actionJson,
      priority: rule.priority,
      enabled: rule.enabled,
      match_count: rule.matchCount,
    };
  }
}

// ─── Controller ───────────────────────────────────────────────────────────────

@ApiTags('rules')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('rules')
export class RulesController {
  constructor(private readonly service: RulesService) {}

  @Get()
  @ApiOperation({ summary: 'List all rules' })
  findAll(@Request() req) { return this.service.findAll(req.user.id); }

  @Post()
  @ApiOperation({ summary: 'Create a new rule' })
  create(@Request() req, @Body() dto: CreateRuleDto) { return this.service.create(req.user.id, dto); }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a rule' })
  update(@Request() req, @Param('id') id: string, @Body() dto: UpdateRuleDto) { return this.service.update(req.user.id, id, dto); }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete a rule' })
  delete(@Request() req, @Param('id') id: string) { return this.service.delete(req.user.id, id); }
}

// ─── Module ───────────────────────────────────────────────────────────────────

@Module({ providers: [RulesService], controllers: [RulesController], exports: [RulesService] })
export class RulesModule {}
