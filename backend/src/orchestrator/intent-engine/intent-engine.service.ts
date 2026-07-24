import { Injectable } from '@nestjs/common';

@Injectable()
export class IntentEngineService {
  async detectIntent(requestText: string): Promise<{ domain: string, confidence: number }> {
    // In full implementation, this uses a small fast LLM (e.g., Haiku) to classify the request.
    // MVP stub:
    const lower = requestText.toLowerCase();
    if (lower.includes('fix') || lower.includes('build')) return { domain: 'coding', confidence: 0.9 };
    if (lower.includes('search') || lower.includes('find')) return { domain: 'research', confidence: 0.85 };
    return { domain: 'general', confidence: 0.5 };
  }
}
