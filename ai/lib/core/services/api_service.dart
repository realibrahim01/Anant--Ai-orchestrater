import 'dart:async';
import 'package:dio/dio.dart';
import '../models/models.dart';

/// Singleton REST API client.
/// All methods throw [ApiException] on non-2xx responses.
class ApiService {
  final Dio _dio;
  String? _accessToken;

  ApiService({String baseUrl = 'http://localhost:3000'})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'Content-Type': 'application/json'},
        )) {
    _dio.interceptors.add(_AuthInterceptor(this));
    _dio.interceptors.add(_RetryInterceptor(_dio));
  }

  // ─── Auth ──────────────────────────────────────────────────────────────────

  Future<AuthTokens> login(String email, String password) async {
    final res = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    final tokens = AuthTokens.fromJson(res.data as Map<String, dynamic>);
    _accessToken = tokens.accessToken;
    return tokens;
  }

  Future<AuthTokens> refresh(String refreshToken) async {
    final res = await _dio.post('/auth/refresh', data: {
      'refresh_token': refreshToken,
    });
    final tokens = AuthTokens.fromJson(res.data as Map<String, dynamic>);
    _accessToken = tokens.accessToken;
    return tokens;
  }

  void setToken(String token) => _accessToken = token;
  String? get accessToken => _accessToken;

  // ─── Projects ──────────────────────────────────────────────────────────────

  Future<List<Project>> getProjects() async {
    final res = await _dio.get('/projects');
    return (res.data as List<dynamic>)
        .map((e) => Project.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Project> createProject({
    required String name,
    String? workspacePath,
    String? gitRemote,
  }) async {
    final res = await _dio.post('/projects', data: {
      'name': name,
      if (workspacePath != null) 'workspace_path': workspacePath,
      if (gitRemote != null) 'git_remote': gitRemote,
    });
    return Project.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Project> getProject(String id) async {
    final res = await _dio.get('/projects/$id');
    return Project.fromJson(res.data as Map<String, dynamic>);
  }

  // ─── Tasks ─────────────────────────────────────────────────────────────────

  Future<Task> submitTask({
    required String projectId,
    required String requestText,
  }) async {
    final res = await _dio.post('/tasks', data: {
      'project_id': projectId,
      'request_text': requestText,
    });
    return Task.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Task> getTask(String id) async {
    final res = await _dio.get('/tasks/$id');
    return Task.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<Task>> getTasks({String? projectId}) async {
    final res = await _dio.get(
      '/tasks',
      queryParameters: projectId != null ? {'project_id': projectId} : null,
    );
    return (res.data as List<dynamic>)
        .map((e) => Task.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getTaskArtifacts(String taskId) async {
    final res = await _dio.get('/tasks/$taskId/artifacts');
    return (res.data as List<dynamic>)
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  // ─── Memory ────────────────────────────────────────────────────────────────

  Future<List<MemoryEntry>> getMemory({String? query}) async {
    final res = await _dio.get(
      '/memory',
      queryParameters: query != null && query.isNotEmpty ? {'q': query} : null,
    );
    return (res.data as List<dynamic>)
        .map((e) => MemoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteMemory(String id) async {
    await _dio.delete('/memory/$id');
  }

  // ─── Rules ─────────────────────────────────────────────────────────────────

  Future<List<Rule>> getRules() async {
    final res = await _dio.get('/rules');
    return (res.data as List<dynamic>)
        .map((e) => Rule.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Rule> createRule(Rule rule) async {
    final res = await _dio.post('/rules', data: rule.toJson());
    return Rule.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Rule> updateRule(String id, Map<String, dynamic> patch) async {
    final res = await _dio.patch('/rules/$id', data: patch);
    return Rule.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteRule(String id) async {
    await _dio.delete('/rules/$id');
  }

  // ─── Skills ────────────────────────────────────────────────────────────────

  Future<List<Skill>> getSkills() async {
    final res = await _dio.get('/skills');
    return (res.data as List<dynamic>)
        .map((e) => Skill.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Skill> updateSkillPermissions(String id, List<String> permissions) async {
    final res = await _dio.patch('/skills/$id/permissions', data: {
      'permissions': permissions,
    });
    return Skill.fromJson(res.data as Map<String, dynamic>);
  }

  // ─── Logs ──────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTaskLogs(String taskId) async {
    final res = await _dio.get('/logs/$taskId');
    return (res.data as List<dynamic>)
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  // ─── Settings ──────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getSettings() async {
    final res = await _dio.get('/settings');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> patch) async {
    final res = await _dio.patch('/settings', data: patch);
    return res.data as Map<String, dynamic>;
  }

  Future<void> saveApiKey(String provider, String rawKey) async {
    await _dio.post('/settings/api-keys', data: {
      'provider': provider,
      'key': rawKey,
    });
  }

  Future<void> removeApiKey(String provider) async {
    await _dio.delete('/settings/api-keys/$provider');
  }
}

// ─── Auth Interceptor ─────────────────────────────────────────────────────────

class _AuthInterceptor extends Interceptor {
  final ApiService _api;

  _AuthInterceptor(this._api);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _api.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      // Token expired — caller should handle re-login
      handler.next(ApiException(
        statusCode: 401,
        message: 'Unauthorized — please log in again',
      ).toDioException(err.requestOptions));
    } else {
      handler.next(err);
    }
  }
}

// ─── Retry Interceptor ────────────────────────────────────────────────────────

class _RetryInterceptor extends Interceptor {
  final Dio _dio;
  static const int _maxRetries = 3;

  _RetryInterceptor(this._dio);

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final extra = err.requestOptions.extra;
    final retryCount = (extra['retry_count'] as int?) ?? 0;

    final shouldRetry = retryCount < _maxRetries &&
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout;

    if (shouldRetry) {
      err.requestOptions.extra['retry_count'] = retryCount + 1;
      await Future.delayed(
        Duration(milliseconds: 500 * (retryCount + 1)),
      );
      try {
        final response = await _dio.request(
          err.requestOptions.path,
          options: Options(
            method: err.requestOptions.method,
            headers: err.requestOptions.headers,
          ),
          data: err.requestOptions.data,
          queryParameters: err.requestOptions.queryParameters,
        );
        return handler.resolve(response);
      } catch (e) {
        // Fall through to original error
      }
    }
    handler.next(err);
  }
}

// ─── ApiException ─────────────────────────────────────────────────────────────

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final dynamic data;

  const ApiException({this.statusCode, required this.message, this.data});

  DioException toDioException(RequestOptions opts) {
    return DioException(
      requestOptions: opts,
      message: message,
    );
  }

  @override
  String toString() => 'ApiException($statusCode): $message';

  static ApiException from(DioException e) {
    final resp = e.response;
    final msg = resp?.data is Map
        ? ((resp!.data as Map)['message'] as String? ?? e.message ?? 'Request failed')
        : (e.message ?? 'Request failed');
    return ApiException(statusCode: resp?.statusCode, message: msg, data: resp?.data);
  }
}
