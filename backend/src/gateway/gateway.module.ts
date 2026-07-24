import { Module, Global } from '@nestjs/common';
import { JwtModule } from '@nestjs/jwt';
import { TasksGateway } from './tasks.gateway';

@Global()
@Module({
  imports: [
    JwtModule.register({
      secret: process.env.JWT_SECRET ?? 'fallback-dev-secret',
    }),
  ],
  providers: [TasksGateway],
  exports: [TasksGateway],
})
export class GatewayModule {}
