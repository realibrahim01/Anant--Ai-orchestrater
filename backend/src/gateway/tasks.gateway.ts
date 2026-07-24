import {
  WebSocketGateway,
  WebSocketServer,
  OnGatewayConnection,
  OnGatewayDisconnect,
  SubscribeMessage,
  MessageBody,
  ConnectedSocket,
} from '@nestjs/websockets';
import { Server, Socket } from 'socket.io';
import { JwtService } from '@nestjs/jwt';

@WebSocketGateway({
  cors: { origin: '*' }, // Re-restrict in prod
})
export class TasksGateway implements OnGatewayConnection, OnGatewayDisconnect {
  @WebSocketServer()
  server: Server;

  constructor(private readonly jwtService: JwtService) {}

  async handleConnection(client: Socket) {
    const token = client.handshake.query.token as string;
    if (!token) {
      client.disconnect(true);
      return;
    }
    try {
      const payload = this.jwtService.verify(token, {
        secret: process.env.JWT_SECRET,
      });
      // Store userId on the socket for future validation
      client.data.userId = payload.sub;
      
      // Also grab task ID if passed in path or query
      const taskId = client.handshake.query.taskId as string;
      if (taskId) {
        client.join(`task:${taskId}`);
      }
    } catch (e) {
      client.disconnect(true);
    }
  }

  handleDisconnect(client: Socket) {
    // automatic cleanup
  }

  // Allow clients to explicitly subscribe to a task after connecting
  @SubscribeMessage('subscribe_task')
  handleSubscribeTask(@MessageBody() data: { taskId: string }, @ConnectedSocket() client: Socket) {
    if (data?.taskId) {
      client.join(`task:${data.taskId}`);
    }
  }

  @SubscribeMessage('unsubscribe_task')
  handleUnsubscribeTask(@MessageBody() data: { taskId: string }, @ConnectedSocket() client: Socket) {
    if (data?.taskId) {
      client.leave(`task:${data.taskId}`);
    }
  }

  // ─── Called by OrchestratorService to push events ─────────────────────────

  emitTaskStageEvent(taskId: string, payload: any) {
    this.server.to(`task:${taskId}`).emit('task_stage', payload);
  }
}
