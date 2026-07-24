import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../data/mock_data.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

final _uuid = Uuid();

// ─── Feature Flag ─────────────────────────────────────────────────────────────
// Set to true once a valid API key/token is stored to enable real API calls.
// For MVP, flip this manually or wire it to the settings screen.
final useRealApiProvider = StateProvider<bool>((ref) => false);

// ─── Service Providers ────────────────────────────────────────────────────────

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(baseUrl: 'http://localhost:3000');
});

final wsServiceProvider = Provider<WebSocketService>((ref) {
  final api = ref.watch(apiServiceProvider);
  return WebSocketService(
    baseWsUrl: 'ws://localhost:3000',
    accessToken: api.accessToken,
  );
});

// ─── Auth Provider ────────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(apiServiceProvider));
});

class AuthState {
  final bool isLoggedIn;
  final String? error;

  const AuthState({this.isLoggedIn = false, this.error});
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _api;

  AuthNotifier(this._api) : super(const AuthState());

  Future<void> login(String email, String password) async {
    try {
      await _api.login(email, password);
      state = const AuthState(isLoggedIn: true);
    } on ApiException catch (e) {
      state = AuthState(isLoggedIn: false, error: e.message);
    }
  }

  void logout() {
    _api.setToken('');
    state = const AuthState(isLoggedIn: false);
  }
}

// ─── Navigation Provider ──────────────────────────────────────────────────────

final selectedNavIndexProvider = StateProvider<int>((ref) => 0);

// ─── Projects Provider ────────────────────────────────────────────────────────

final selectedProjectProvider = StateProvider<Project?>((ref) => mockProjects.first);

final projectsProvider = StateNotifierProvider<ProjectsNotifier, List<Project>>((ref) {
  return ProjectsNotifier(ref);
});

class ProjectsNotifier extends StateNotifier<List<Project>> {
  final Ref _ref;

  ProjectsNotifier(this._ref) : super(mockProjects) {
    _load();
  }

  Future<void> _load() async {
    if (!_ref.read(useRealApiProvider)) return;
    try {
      final projects = await _ref.read(apiServiceProvider).getProjects();
      state = projects;
    } catch (_) {
      // Keep mock data on failure
    }
  }

  void addProject(Project project) {
    state = [...state, project];
  }
}

// ─── Tasks Provider ───────────────────────────────────────────────────────────

final tasksProvider = StateNotifierProvider<TasksNotifier, List<Task>>((ref) {
  return TasksNotifier(ref);
});

class TasksNotifier extends StateNotifier<List<Task>> {
  final Ref _ref;
  final Map<String, StreamSubscription<TaskStageEvent>> _wsSubs = {};

  TasksNotifier(this._ref) : super(mockTasks) {
    _load();
  }

  Future<void> _load() async {
    if (!_ref.read(useRealApiProvider)) return;
    try {
      final tasks = await _ref.read(apiServiceProvider).getTasks();
      state = tasks;
      // Subscribe to any still-active tasks
      for (final t in tasks) {
        if (!t.status.isTerminal) _subscribeToTask(t.id);
      }
    } catch (_) {
      // Keep mock data on failure
    }
  }

  void addTask(Task task) {
    state = [task, ...state];
  }

  void updateTask(Task updated) {
    state = state.map((t) => t.id == updated.id ? updated : t).toList();
  }

  /// Subscribe to WebSocket stage events for a task.
  void connectTaskStream(String taskId) {
    if (_wsSubs.containsKey(taskId)) return;
    if (!_ref.read(useRealApiProvider)) return;

    final sub = _ref.read(wsServiceProvider).subscribeToTask(taskId).listen(
      (event) => _applyStageEvent(event),
      onError: (_) {/* Log, don't crash */},
    );
    _wsSubs[taskId] = sub;
  }

  void _applyStageEvent(TaskStageEvent event) {
    final taskIndex = state.indexWhere((t) => t.id == event.taskId);
    if (taskIndex < 0) return;

    final task = state[taskIndex];
    List<TaskStep> steps = List.of(task.steps);

    if (event.step != null) {
      final stepIdx = steps.indexWhere((s) => s.id == event.step!.id);
      if (stepIdx >= 0) {
        steps[stepIdx] = event.step!;
      } else {
        steps = [...steps, event.step!];
      }
    }

    final updated = task.copyWith(
      status: event.stage,
      steps: steps,
      completedAt: event.stage.isTerminal ? DateTime.now() : null,
    );
    updateTask(updated);

    // Unsubscribe on terminal state
    if (event.stage.isTerminal) {
      _wsSubs[event.taskId]?.cancel();
      _wsSubs.remove(event.taskId);
    }
  }

  @override
  void dispose() {
    for (final sub in _wsSubs.values) {
      sub.cancel();
    }
    super.dispose();
  }
}

final selectedTaskProvider = StateProvider<Task?>((ref) => null);

// ─── Chat Provider ────────────────────────────────────────────────────────────

final chatMessagesProvider =
    StateNotifierProvider<ChatNotifier, List<ChatMessage>>((ref) {
  return ChatNotifier(ref);
});

class ChatNotifier extends StateNotifier<List<ChatMessage>> {
  final Ref _ref;

  ChatNotifier(this._ref) : super(mockMessages);

  Future<void> sendMessage(String content) async {
    final userMsg = ChatMessage(
      id: _uuid.v4(),
      role: MessageRole.user,
      content: content,
      timestamp: DateTime.now(),
    );
    state = [...state, userMsg];

    final assistantId = _uuid.v4();
    final streamingMsg = ChatMessage(
      id: assistantId,
      role: MessageRole.assistant,
      content: '',
      state: MessageState.streaming,
      timestamp: DateTime.now(),
    );
    state = [...state, streamingMsg];

    await Future.delayed(const Duration(milliseconds: 600));

    String? taskId;

    if (_ref.read(useRealApiProvider)) {
      // ── Real API path ──────────────────────────────────────────────────────
      try {
        final project = _ref.read(selectedProjectProvider);
        if (project != null && _detectActionable(content)) {
          final task = await _ref.read(apiServiceProvider).submitTask(
            projectId: project.id,
            requestText: content,
          );
          _ref.read(tasksProvider.notifier).addTask(task);
          _ref.read(tasksProvider.notifier).connectTaskStream(task.id);
          taskId = task.id;
        }
      } on ApiException catch (e) {
        state = state.map((m) {
          if (m.id == assistantId) {
            return m.copyWith(
              content: '⚠️ API error: ${e.message}',
              state: MessageState.error,
            );
          }
          return m;
        }).toList();
        return;
      }
    } else {
      // ── Mock path ─────────────────────────────────────────────────────────
      final isActionable = _detectActionable(content);
      if (isActionable) {
        final newTaskId = _uuid.v4();
        _createMockTask(newTaskId, content);
        taskId = newTaskId;
      }
    }

    final response = _generateResponse(content, taskId);
    state = state.map((m) {
      if (m.id == assistantId) {
        return m.copyWith(
          content: response,
          state: MessageState.done,
          taskId: taskId,
        );
      }
      return m;
    }).toList();
  }

  bool _detectActionable(String msg) {
    final lower = msg.toLowerCase();
    return lower.contains('fix') ||
        lower.contains('build') ||
        lower.contains('create') ||
        lower.contains('generate') ||
        lower.contains('run') ||
        lower.contains('launch') ||
        lower.contains('automate') ||
        lower.contains('deploy');
  }

  void _createMockTask(String taskId, String request) {
    final project = _ref.read(selectedProjectProvider);
    if (project == null) return;
    final task = Task(
      id: taskId,
      projectId: project.id,
      requestText: request,
      status: TaskStatus.plan,
      domain: 'coding',
      createdAt: DateTime.now(),
      steps: [
        TaskStep(
          id: _uuid.v4(),
          skillName: 'coding.context',
          description: 'Gathering workspace context',
          verdict: VerificationVerdict.pending,
        ),
      ],
    );
    _ref.read(tasksProvider.notifier).addTask(task);
  }

  String _generateResponse(String input, String? taskId) {
    if (taskId != null) {
      return '**Got it.** I\'m working on that now.\n\n'
          'A new task has been created — you can follow the step-by-step progress in the **Timeline** tab.\n\n'
          'I\'ll notify you when verification passes.';
    }
    return 'I can help with that! To get started, try describing a specific task like:\n\n'
        '• *"Fix the build errors in my project"*\n'
        '• *"Generate a landing page from my brand doc"*\n'
        '• *"Open VS Code and navigate to the src folder"*';
  }
}

// ─── Memory Provider ──────────────────────────────────────────────────────────

final memoryProvider =
    StateNotifierProvider<MemoryNotifier, List<MemoryEntry>>((ref) {
  return MemoryNotifier(ref);
});

class MemoryNotifier extends StateNotifier<List<MemoryEntry>> {
  final Ref _ref;

  MemoryNotifier(this._ref) : super(mockMemoryEntries) {
    _load();
  }

  Future<void> _load() async {
    if (!_ref.read(useRealApiProvider)) return;
    try {
      final entries = await _ref.read(apiServiceProvider).getMemory();
      state = entries;
    } catch (_) {}
  }

  Future<void> deleteEntry(String id) async {
    state = state.where((m) => m.id != id).toList();
    if (_ref.read(useRealApiProvider)) {
      try {
        await _ref.read(apiServiceProvider).deleteMemory(id);
      } catch (_) {
        // Optimistic delete — ignore error (already removed locally)
      }
    }
  }
}

final memorySearchProvider = StateProvider<String>((ref) => '');

final filteredMemoryProvider = Provider<List<MemoryEntry>>((ref) {
  final all = ref.watch(memoryProvider);
  final query = ref.watch(memorySearchProvider).toLowerCase();
  if (query.isEmpty) return all;
  return all.where((m) =>
      m.summary.toLowerCase().contains(query) ||
      m.tags.any((t) => t.toLowerCase().contains(query))).toList();
});

// ─── Rules Provider ───────────────────────────────────────────────────────────

final rulesProvider =
    StateNotifierProvider<RulesNotifier, List<Rule>>((ref) {
  return RulesNotifier(ref);
});

class RulesNotifier extends StateNotifier<List<Rule>> {
  final Ref _ref;

  RulesNotifier(this._ref) : super(mockRules) {
    _load();
  }

  Future<void> _load() async {
    if (!_ref.read(useRealApiProvider)) return;
    try {
      final rules = await _ref.read(apiServiceProvider).getRules();
      state = rules;
    } catch (_) {}
  }

  Future<void> toggleRule(String id) async {
    final updated = state.map((r) {
      if (r.id == id) {
        return Rule(
          id: r.id,
          name: r.name,
          description: r.description,
          trigger: r.trigger,
          triggerPattern: r.triggerPattern,
          action: r.action,
          priority: r.priority,
          enabled: !r.enabled,
          matchCount: r.matchCount,
        );
      }
      return r;
    }).toList();
    state = updated;

    if (_ref.read(useRealApiProvider)) {
      final rule = updated.firstWhere((r) => r.id == id);
      try {
        await _ref.read(apiServiceProvider).updateRule(id, {'enabled': rule.enabled});
      } catch (_) {}
    }
  }

  Future<void> deleteRule(String id) async {
    state = state.where((r) => r.id != id).toList();
    if (_ref.read(useRealApiProvider)) {
      try {
        await _ref.read(apiServiceProvider).deleteRule(id);
      } catch (_) {}
    }
  }
}

// ─── Skills Provider ──────────────────────────────────────────────────────────

final skillsProvider =
    StateNotifierProvider<SkillsNotifier, List<Skill>>((ref) {
  return SkillsNotifier(ref);
});

class SkillsNotifier extends StateNotifier<List<Skill>> {
  final Ref _ref;

  SkillsNotifier(this._ref) : super(mockSkills) {
    _load();
  }

  Future<void> _load() async {
    if (!_ref.read(useRealApiProvider)) return;
    try {
      final skills = await _ref.read(apiServiceProvider).getSkills();
      state = skills;
    } catch (_) {}
  }

  void toggleSkill(String id) {
    state = state.map((s) {
      if (s.id == id) {
        return Skill(
          id: s.id,
          name: s.name,
          version: s.version,
          description: s.description,
          permissions: s.permissions,
          tools: s.tools,
          enabled: !s.enabled,
          domain: s.domain,
          usageCount: s.usageCount,
        );
      }
      return s;
    }).toList();
  }
}

// ─── API Keys Provider ────────────────────────────────────────────────────────

final apiKeysProvider =
    StateNotifierProvider<ApiKeysNotifier, List<ApiKeyEntry>>((ref) {
  return ApiKeysNotifier(ref);
});

class ApiKeysNotifier extends StateNotifier<List<ApiKeyEntry>> {
  final Ref _ref;

  ApiKeysNotifier(this._ref) : super(mockApiKeys);

  /// Save a new API key for a provider (masks it for display).
  Future<void> updateKey(String id, String rawKey) async {
    if (rawKey.trim().isEmpty) return;
    final masked = _maskKey(rawKey.trim());
    state = state.map((e) {
      if (e.id == id) {
        return e.copyWith(
          configured: true,
          maskedKey: masked,
          lastUsed: DateTime.now(),
        );
      }
      return e;
    }).toList();

    if (_ref.read(useRealApiProvider)) {
      try {
        final entry = state.firstWhere((e) => e.id == id);
        await _ref.read(apiServiceProvider).saveApiKey(entry.providerKey, rawKey.trim());
      } catch (_) {}
    }
  }

  /// Remove key (set unconfigured).
  Future<void> removeKey(String id) async {
    final entry = state.firstWhere((e) => e.id == id);
    state = state.map((e) {
      if (e.id == id) {
        return e.copyWith(configured: false, maskedKey: null, lastUsed: null);
      }
      return e;
    }).toList();

    if (_ref.read(useRealApiProvider)) {
      try {
        await _ref.read(apiServiceProvider).removeApiKey(entry.providerKey);
      } catch (_) {}
    }
  }

  /// Change the selected model for a provider.
  void selectModel(String id, String modelId) {
    state = state.map((e) {
      if (e.id == id) {
        return e.copyWith(selectedModelId: modelId);
      }
      return e;
    }).toList();
  }

  /// Mask a key for display: first 12 chars + dots + last 4.
  String _maskKey(String raw) {
    if (raw.length <= 16) return '•' * raw.length;
    final prefix = raw.substring(0, 12);
    final suffix = raw.substring(raw.length - 4);
    return '$prefix••••••••••••$suffix';
  }
}

// ─── Task Logs Provider ───────────────────────────────────────────────────────

final taskLogsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((ref, taskId) async {
  if (!ref.read(useRealApiProvider)) return [];
  return ref.read(apiServiceProvider).getTaskLogs(taskId);
});
