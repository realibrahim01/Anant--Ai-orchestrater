import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../data/mock_data.dart';

final _uuid = Uuid();

// ─── Navigation Provider ──────────────────────────────────────────────────────

final selectedNavIndexProvider = StateProvider<int>((ref) => 0);

// ─── Projects Provider ────────────────────────────────────────────────────────

final selectedProjectProvider = StateProvider<Project?>((ref) => mockProjects.first);

final projectsProvider = StateNotifierProvider<ProjectsNotifier, List<Project>>((ref) {
  return ProjectsNotifier();
});

class ProjectsNotifier extends StateNotifier<List<Project>> {
  ProjectsNotifier() : super(mockProjects);

  void addProject(Project project) {
    state = [...state, project];
  }
}

// ─── Tasks Provider ───────────────────────────────────────────────────────────

final tasksProvider = StateNotifierProvider<TasksNotifier, List<Task>>((ref) {
  return TasksNotifier();
});

class TasksNotifier extends StateNotifier<List<Task>> {
  TasksNotifier() : super(mockTasks);

  void addTask(Task task) {
    state = [task, ...state];
  }

  void updateTask(Task updated) {
    state = state.map((t) => t.id == updated.id ? updated : t).toList();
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

    // Simulate streaming assistant response
    final assistantId = _uuid.v4();
    final streamingMsg = ChatMessage(
      id: assistantId,
      role: MessageRole.assistant,
      content: '',
      state: MessageState.streaming,
      timestamp: DateTime.now(),
    );
    state = [...state, streamingMsg];

    await Future.delayed(const Duration(milliseconds: 800));

    // Simulate task creation for coding/automation intents
    final isActionable = _detectActionable(content);
    final taskId = isActionable ? _uuid.v4() : null;

    if (isActionable) {
      _createMockTask(taskId!, content);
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
  return MemoryNotifier();
});

class MemoryNotifier extends StateNotifier<List<MemoryEntry>> {
  MemoryNotifier() : super(mockMemoryEntries);

  void deleteEntry(String id) {
    state = state.where((m) => m.id != id).toList();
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
  return RulesNotifier();
});

class RulesNotifier extends StateNotifier<List<Rule>> {
  RulesNotifier() : super(mockRules);

  void toggleRule(String id) {
    state = state.map((r) {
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
  }

  void deleteRule(String id) {
    state = state.where((r) => r.id != id).toList();
  }
}

// ─── Skills Provider ──────────────────────────────────────────────────────────

final skillsProvider =
    StateNotifierProvider<SkillsNotifier, List<Skill>>((ref) {
  return SkillsNotifier();
});

class SkillsNotifier extends StateNotifier<List<Skill>> {
  SkillsNotifier() : super(mockSkills);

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
  return ApiKeysNotifier();
});

class ApiKeysNotifier extends StateNotifier<List<ApiKeyEntry>> {
  ApiKeysNotifier() : super(mockApiKeys);

  /// Save a new API key for a provider (masks it for display).
  void updateKey(String id, String rawKey) {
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
  }

  /// Remove key (set unconfigured).
  void removeKey(String id) {
    state = state.map((e) {
      if (e.id == id) {
        return e.copyWith(configured: false, maskedKey: null, lastUsed: null);
      }
      return e;
    }).toList();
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
