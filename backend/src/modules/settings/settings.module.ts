import { Injectable, Module, Controller, Get, Patch, Post, Delete, Body, Param, UseGuards, Request } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaService } from '../../prisma/prisma.service';
import { IsObject, IsBoolean, IsNumber, IsOptional, IsString } from 'class-validator';

// ─── DTO ──────────────────────────────────────────────────────────────────────

export class UpdateSettingsDto {
  @IsObject() @IsOptional() preferred_models?: object;
  @IsNumber() @IsOptional() max_token_budget?: number;
  @IsBoolean() @IsOptional() enable_local_llm?: boolean;
}

export class AddApiKeyDto {
  @IsString() provider: string;
  @IsString() key: string;
}

// ─── Service ──────────────────────────────────────────────────────────────────

@Injectable()
export class SettingsService {
  constructor(private readonly prisma: PrismaService) {}

  async getSettings(userId: string) {
    let settings = await this.prisma.userSettings.findUnique({ where: { userId } });
    if (!settings) {
      settings = await this.prisma.userSettings.create({ data: { userId } });
    }
    return {
      preferred_models: settings.preferredModels,
      max_token_budget: settings.maxTokenBudget,
      enable_local_llm: settings.enableLocalLlm,
    };
  }

  async updateSettings(userId: string, dto: UpdateSettingsDto) {
    const data: any = {};
    if (dto.preferred_models !== undefined) data.preferredModels = dto.preferred_models;
    if (dto.max_token_budget !== undefined) data.maxTokenBudget = dto.max_token_budget;
    if (dto.enable_local_llm !== undefined) data.enableLocalLlm = dto.enable_local_llm;

    const settings = await this.prisma.userSettings.upsert({
      where: { userId },
      update: data,
      create: { userId, ...data },
    });
    return {
      preferred_models: settings.preferredModels,
      max_token_budget: settings.maxTokenBudget,
      enable_local_llm: settings.enableLocalLlm,
    };
  }

  // MVP: we store keys in plaintext/simple encrypt just to satisfy schema for now
  async addApiKey(userId: string, dto: AddApiKeyDto) {
    await this.prisma.apiKey.upsert({
      where: { userId_provider: { userId, provider: dto.provider } },
      update: { encryptedKey: dto.key }, // in real app: encrypt this!
      create: { userId, provider: dto.provider, encryptedKey: dto.key },
    });
  }

  async removeApiKey(userId: string, provider: string) {
    await this.prisma.apiKey.deleteMany({
      where: { userId, provider },
    });
  }
}

// ─── Controller ───────────────────────────────────────────────────────────────

@ApiTags('settings')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('settings')
export class SettingsController {
  constructor(private readonly service: SettingsService) {}

  @Get()
  @ApiOperation({ summary: 'Get user settings' })
  getSettings(@Request() req) { return this.service.getSettings(req.user.id); }

  @Patch()
  @ApiOperation({ summary: 'Update user settings' })
  updateSettings(@Request() req, @Body() dto: UpdateSettingsDto) { return this.service.updateSettings(req.user.id, dto); }

  @Post('api-keys')
  @ApiOperation({ summary: 'Add an API key' })
  addApiKey(@Request() req, @Body() dto: AddApiKeyDto) { return this.service.addApiKey(req.user.id, dto); }

  @Delete('api-keys/:provider')
  @ApiOperation({ summary: 'Remove an API key' })
  removeApiKey(@Request() req, @Param('provider') provider: string) { return this.service.removeApiKey(req.user.id, provider); }
}

// ─── Module ───────────────────────────────────────────────────────────────────

@Module({ providers: [SettingsService], controllers: [SettingsController], exports: [SettingsService] })
export class SettingsModule {}
