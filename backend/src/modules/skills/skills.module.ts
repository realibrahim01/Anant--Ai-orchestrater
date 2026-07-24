import { Injectable, Module, Controller, Get, Patch, Body, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaService } from '../../prisma/prisma.service';
import { IsArray, IsString } from 'class-validator';

// ─── DTO ──────────────────────────────────────────────────────────────────────

export class UpdatePermissionsDto {
  @IsArray() @IsString({ each: true }) permissions: string[];
}

// ─── Service ──────────────────────────────────────────────────────────────────

@Injectable()
export class SkillsService {
  constructor(private readonly prisma: PrismaService) {}

  async findAll() {
    const skills = await this.prisma.skill.findMany({
      orderBy: { name: 'asc' },
    });
    return skills.map(this.mapToResponse);
  }

  // NOTE: In MVP, modifying permissions per-user isn't fully implemented in the db schema,
  // we patch the global skill manifest for now, or just return the existing skill.
  // In a real multi-tenant setup, this would be a user_skill_permissions join table.
  async updatePermissions(id: string, dto: UpdatePermissionsDto) {
    const skill = await this.prisma.skill.findUnique({ where: { id } });
    if (!skill) return null;

    const manifest: any = skill.manifestJson || {};
    manifest.permissions = dto.permissions;

    const updated = await this.prisma.skill.update({
      where: { id },
      data: { manifestJson: manifest },
    });
    
    return this.mapToResponse(updated);
  }

  private mapToResponse(skill: any) {
    return {
      id: skill.id,
      name: skill.name,
      version: skill.version,
      manifest_json: skill.manifestJson,
      enabled: skill.enabled,
      usage_count: skill.usageCount,
    };
  }
}

// ─── Controller ───────────────────────────────────────────────────────────────

@ApiTags('skills')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('skills')
export class SkillsController {
  constructor(private readonly service: SkillsService) {}

  @Get()
  @ApiOperation({ summary: 'List installed skills' })
  findAll() { return this.service.findAll(); }

  @Patch(':id/permissions')
  @ApiOperation({ summary: 'Update permissions granted to a skill' })
  updatePermissions(@Param('id') id: string, @Body() dto: UpdatePermissionsDto) { return this.service.updatePermissions(id, dto); }
}

// ─── Module ───────────────────────────────────────────────────────────────────

@Module({ providers: [SkillsService], controllers: [SkillsController], exports: [SkillsService] })
export class SkillsModule {}
