import { Injectable, OnModuleDestroy } from '@nestjs/common';
import Redis from 'ioredis';

@Injectable()
export class RedisService extends Redis implements OnModuleDestroy {
  constructor() {
    super({
      host: process.env.REDIS_HOST ?? 'localhost',
      port: parseInt(process.env.REDIS_PORT ?? '6379', 10),
      password: process.env.REDIS_PASSWORD || undefined,
      retryStrategy: (times) => Math.min(times * 100, 3000),
      maxRetriesPerRequest: 3,
    });

    this.on('error', (err) => {
      if (process.env.NODE_ENV !== 'test') {
        console.warn('[Redis] Connection error:', err.message);
      }
    });
  }

  async onModuleDestroy() {
    await this.quit();
  }

  // ── Session / short-term memory helpers ──────────────────────────────────

  async setSession(sessionId: string, data: object, ttlSeconds = 3600): Promise<void> {
    await this.setex(`session:${sessionId}`, ttlSeconds, JSON.stringify(data));
  }

  async getSession<T>(sessionId: string): Promise<T | null> {
    const raw = await this.get(`session:${sessionId}`);
    return raw ? (JSON.parse(raw) as T) : null;
  }

  async deleteSession(sessionId: string): Promise<void> {
    await this.del(`session:${sessionId}`);
  }

  // ── Task state cache ──────────────────────────────────────────────────────

  async cacheTaskState(taskId: string, data: object, ttlSeconds = 86400): Promise<void> {
    await this.setex(`task:${taskId}`, ttlSeconds, JSON.stringify(data));
  }

  async getCachedTaskState<T>(taskId: string): Promise<T | null> {
    const raw = await this.get(`task:${taskId}`);
    return raw ? (JSON.parse(raw) as T) : null;
  }

  // ── Rate limiting / token budget ──────────────────────────────────────────

  async incrementTokenSpend(userId: string, tokens: number): Promise<number> {
    const key = `tokens:${userId}:${new Date().toISOString().slice(0, 10)}`;
    const total = await this.incrby(key, tokens);
    await this.expire(key, 86400); // 24h TTL
    return total;
  }

  async getTokenSpend(userId: string): Promise<number> {
    const key = `tokens:${userId}:${new Date().toISOString().slice(0, 10)}`;
    return parseInt((await this.get(key)) ?? '0', 10);
  }
}
