import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class PermissionService {
  constructor(private readonly prisma: PrismaService) {}

  // In MVP, we check if the requested tool belongs to a skill that is enabled.
  async canExecuteTool(toolName: string): Promise<boolean> {
    const skills = await this.prisma.skill.findMany({
      where: { enabled: true },
    });

    for (const skill of skills) {
      const manifest: any = skill.manifestJson || {};
      const tools: string[] = manifest.tools || [];
      if (tools.includes(toolName)) {
        return true;
      }
    }
    
    return false;
  }
}
