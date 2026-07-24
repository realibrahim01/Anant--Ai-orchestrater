import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';

@Injectable()
export class RuleEngineService {
  constructor(private readonly prisma: PrismaService) {}

  async evaluateRules(taskId: string, userId: string, requestText: string): Promise<any[]> {
    // 1. Fetch active rules for user
    const rules = await this.prisma.rule.findMany({
      where: { userId, enabled: true },
    });

    // 2. Evaluate if any rules match the context (e.g. regex on requestText)
    const matchedRules = [];
    for (const rule of rules) {
      const trigger: any = rule.triggerJson || {};
      if (trigger.type === 'manual' || trigger.type === 'file_change') {
        // Simplified check for MVP
        if (trigger.pattern && requestText.match(new RegExp(trigger.pattern, 'i'))) {
          matchedRules.push(rule);
        }
      }
    }

    return matchedRules;
  }
}
