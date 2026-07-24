import { IsString, IsOptional, IsUUID } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';

export class CreateTaskDto {
  @ApiProperty({ example: 'uuid-of-project' })
  @IsUUID()
  project_id: string;

  @ApiProperty({ example: 'Fix the TypeScript build errors in the checkout module' })
  @IsString()
  request_text: string;
}

export class TaskResponseDto {
  @ApiProperty() id: string;
  @ApiProperty() project_id: string;
  @ApiProperty() user_id: string;
  @ApiProperty() request_text: string;
  @ApiProperty() status: string;
  @ApiProperty({ required: false }) domain?: string;
  @ApiProperty() created_at: string;
  @ApiProperty({ required: false }) completed_at?: string;
  @ApiProperty({ type: 'array', items: { type: 'object' } }) steps: object[];
}
