import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/models.dart';

/// Manages WebSocket connections to the backend task streaming gateway.
///
/// The backend emits Socket.IO-style JSON frames on
/// `ws://host/tasks/:id/stream`. Each frame is a [TaskStageEvent].
class WebSocketService {
  final String _baseWsUrl;
  String? _accessToken;

  // Active subscriptions keyed by taskId
  final Map<String, _TaskSubscription> _subscriptions = {};

  WebSocketService({
    String baseWsUrl = 'ws://localhost:3000',
    String? accessToken,
  })  : _baseWsUrl = baseWsUrl,
        _accessToken = accessToken;

  void updateToken(String? token) {
    _accessToken = token;
  }

  /// Subscribe to real-time stage events for a task.
  /// Returns a broadcast [Stream<TaskStageEvent>].
  ///
  /// Automatically reconnects with exponential backoff on disconnect
  /// until [cancelSubscription] is called or the task reaches a terminal state.
  Stream<TaskStageEvent> subscribeToTask(String taskId) {
    if (_subscriptions.containsKey(taskId)) {
      return _subscriptions[taskId]!.stream;
    }
    final sub = _TaskSubscription(
      taskId: taskId,
      baseWsUrl: _baseWsUrl,
      accessToken: _accessToken,
    );
    _subscriptions[taskId] = sub;
    sub.connect();
    return sub.stream;
  }

  /// Cancel an active subscription and close its WebSocket.
  void cancelSubscription(String taskId) {
    _subscriptions[taskId]?.dispose();
    _subscriptions.remove(taskId);
  }

  /// Cancel all subscriptions (call on logout / app teardown).
  void dispose() {
    for (final sub in _subscriptions.values) {
      sub.dispose();
    }
    _subscriptions.clear();
  }
}

class _TaskSubscription {
  final String taskId;
  final String baseWsUrl;
  final String? accessToken;

  WebSocketChannel? _channel;
  bool _disposed = false;
  int _retryCount = 0;
  static const int _maxRetries = 5;

  final StreamController<TaskStageEvent> _controller =
      StreamController<TaskStageEvent>.broadcast();

  Stream<TaskStageEvent> get stream => _controller.stream;

  _TaskSubscription({
    required this.taskId,
    required this.baseWsUrl,
    this.accessToken,
  });

  void connect() async {
    if (_disposed) return;

    final uri = Uri.parse(
      '$baseWsUrl/tasks/$taskId/stream'
      '${accessToken != null ? "?token=$accessToken" : ""}',
    );

    try {
      _channel = WebSocketChannel.connect(uri);

      _channel!.stream.listen(
        (data) {
          _retryCount = 0; // Reset on successful message
          try {
            final json = jsonDecode(data as String) as Map<String, dynamic>;
            final event = TaskStageEvent.fromJson(json);
            _controller.add(event);

            // Auto-cancel once terminal
            if (event.stage.isTerminal) {
              dispose();
            }
          } catch (e) {
            // Malformed frame — ignore
          }
        },
        onError: (error) => _scheduleReconnect(),
        onDone: () {
          if (!_disposed) _scheduleReconnect();
        },
        cancelOnError: false,
      );
    } catch (e) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed || _retryCount >= _maxRetries) {
      if (!_disposed) {
        _controller.addError(WebSocketReconnectFailure(taskId));
      }
      return;
    }
    _retryCount++;
    final delay = Duration(milliseconds: 500 * (1 << (_retryCount - 1)));
    Future.delayed(delay, () {
      if (!_disposed) connect();
    });
  }

  void dispose() {
    _disposed = true;
    _channel?.sink.close();
    _controller.close();
  }
}

class WebSocketReconnectFailure implements Exception {
  final String taskId;
  const WebSocketReconnectFailure(this.taskId);

  @override
  String toString() => 'WebSocketReconnectFailure: gave up reconnecting to task $taskId';
}
