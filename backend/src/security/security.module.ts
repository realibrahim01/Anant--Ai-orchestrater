import { Module, Global } from '@nestjs/common';
import { PermissionService } from './permission.service';

@Global()
@Module({
  providers: [PermissionService],
  exports: [PermissionService],
})
export class SecurityModule {}
