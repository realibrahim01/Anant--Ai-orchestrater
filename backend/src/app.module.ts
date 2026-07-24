import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { ThrottlerModule } from '@nestjs/throttler';
import { PrismaModule } from './prisma/prisma.module';
import { RedisModule } from './redis/redis.module';
import { AuthModule } from './modules/auth/auth.module';
import { TasksModule } from './modules/tasks/tasks.module';
import { ProjectsModule } from './modules/projects/projects.module';
import { MemoryModule } from './modules/memory/memory.module';
import { RulesModule } from './modules/rules/rules.module';
import { SkillsModule } from './modules/skills/skills.module';
import { LogsModule } from './modules/logs/logs.module';
import { SettingsModule } from './modules/settings/settings.module';
import { OrchestratorModule } from './orchestrator/orchestrator.module';
import { GatewayModule } from './gateway/gateway.module';
import { SecurityModule } from './security/security.module';
import { LoggingModule } from './logging/logging.module';

@Module({
  imports: [
    // Config (.env loading)
    ConfigModule.forRoot({ isGlobal: true }),

    // Rate limiting
    ThrottlerModule.forRoot([{
      ttl: parseInt(process.env.THROTTLE_TTL ?? '60', 10) * 1000,
      limit: parseInt(process.env.THROTTLE_LIMIT ?? '100', 10),
    }]),

    // Infrastructure
    PrismaModule,
    RedisModule,

    // Security & Logging (shared across all modules)
    SecurityModule,
    LoggingModule,

    // WebSocket gateway
    GatewayModule,

    // Orchestrator (the core AI pipeline)
    OrchestratorModule,

    // API modules
    AuthModule,
    TasksModule,
    ProjectsModule,
    MemoryModule,
    RulesModule,
    SkillsModule,
    LogsModule,
    SettingsModule,
  ],
})
export class AppModule {}
