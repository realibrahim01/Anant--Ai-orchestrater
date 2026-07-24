import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class EventLoggerService {
  constructor(private readonly prisma: PrismaService) {}

  async logEvent(taskId: string, stage: string, payload: object) {
    await this.prisma.log.create({
      data: {
        taskId,
        stage,
        payloadJson: payload,
      },
    });
  }
}
