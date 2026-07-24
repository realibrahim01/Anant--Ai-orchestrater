import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';

@Injectable()
export class PlannerService {
  constructor(private readonly prisma: PrismaService) {}

  async generatePlan(taskId: string, requestText: string, context: any, memory: any): Promise<any> {
    // In full implementation, this hits a reasoning model (e.g. Claude Sonnet 3.5)
    // to break the task down into a JSON array of steps.
    
    // MVP stub:
    const plan = {
      steps: [
        { skill: 'coding.read_file', description: 'Analyze the codebase' },
        { skill: 'coding.write_file', description: 'Apply the fix' }
      ]
    };

    await this.prisma.task.update({
      where: { id: taskId },
      data: { planJson: plan },
    });

    return plan;
  }
}
