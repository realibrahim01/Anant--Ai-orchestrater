import { Module, Global } from '@nestjs/common';
import { EventLoggerService } from './event-logger.service';

@Global()
@Module({
  providers: [EventLoggerService],
  exports: [EventLoggerService],
})
export class LoggingModule {}
