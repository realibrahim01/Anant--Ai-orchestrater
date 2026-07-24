import { Module } from '@nestjs/common';
import { TasksService } from './tasks.service';
import { TasksController } from './tasks.controller';
import { OrchestratorModule } from '../../orchestrator/orchestrator.module';

@Module({
  imports: [OrchestratorModule],
  providers: [TasksService],
  controllers: [TasksController],
  exports: [TasksService],
})
export class TasksModule {}
