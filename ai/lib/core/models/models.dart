import 'package:equatable/equatable.dart';

// ─── Task Models ─────────────────────────────────────────────────────────────

enum TaskStatus {
  created,
  ruleCheck,
  intent,
  context,
  memory,
  plan,
  skillSelect,
  route,
  execute,
  verify,
  done,
  failed,
}

extension TaskStatusLabel on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.created:
        return 'Created';
      case TaskStatus.ruleCheck:
        return 'Rule Check';
      case TaskStatus.intent:
        return 'Intent Detection';
      case TaskStatus.context:
        return 'Context Gathering';
      case TaskStatus.memory:
        return 'Memory Retrieval';
      case TaskStatus.plan:
        return 'Planning';
      case TaskStatus.skillSelect:
        return 'Skill Selection';
      case TaskStatus.route:
        return 'Model Routing';
      case TaskStatus.execute:
        return 'Executing';
      case TaskStatus.verify:
        return 'Verifying';
      case TaskStatus.done:
        return 'Done';
      case TaskStatus.failed:
        return 'Failed';
    }
  }

  bool get isTerminal => this == TaskStatus.done || this == TaskStatus.failed;
  bool get isActive =>
      !isTerminal && this != TaskStatus.created;
}

enum VerificationVerdict { pass, fail, pending }

class TaskStep extends Equatable {
  final String id;
  final String skillName;
  final String description;
  final VerificationVerdict verdict;
  final String? evidence;
  final int retryCount;
  final Duration? duration;

  const TaskStep({
    required this.id,
    required this.skillName,
    required this.description,
    this.verdict = VerificationVerdict.pending,
    this.evidence,
    this.retryCount = 0,
    this.duration,
  });

  @override
  List<Object?> get props =>
      [id, skillName, description, verdict, evidence, retryCount, duration];

  TaskStep copyWith({
    String? id,
    String? skillName,
    String? description,
    VerificationVerdict? verdict,
    String? evidence,
    int? retryCount,
    Duration? duration,
  }) {
    return TaskStep(
      id: id ?? this.id,
      skillName: skillName ?? this.skillName,
      description: description ?? this.description,
      verdict: verdict ?? this.verdict,
      evidence: evidence ?? this.evidence,
      retryCount: retryCount ?? this.retryCount,
      duration: duration ?? this.duration,
    );
  }
}

class Task extends Equatable {
  final String id;
  final String projectId;
  final String requestText;
  final TaskStatus status;
  final List<TaskStep> steps;
  final String? domain;
  final DateTime createdAt;
  final DateTime? completedAt;
  final Map<String, dynamic> metadata;

  const Task({
    required this.id,
    required this.projectId,
    required this.requestText,
    required this.status,
    this.steps = const [],
    this.domain,
    required this.createdAt,
    this.completedAt,
    this.metadata = const {},
  });

  @override
  List<Object?> get props =>
      [id, projectId, requestText, status, steps, domain, createdAt, completedAt];

  Task copyWith({
    String? id,
    String? projectId,
    String? requestText,
    TaskStatus? status,
    List<TaskStep>? steps,
    String? domain,
    DateTime? createdAt,
    DateTime? completedAt,
    Map<String, dynamic>? metadata,
  }) {
    return Task(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      requestText: requestText ?? this.requestText,
      status: status ?? this.status,
      steps: steps ?? this.steps,
      domain: domain ?? this.domain,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      metadata: metadata ?? this.metadata,
    );
  }
}

// ─── Chat Models ─────────────────────────────────────────────────────────────

enum MessageRole { user, assistant, system }

enum MessageState { sending, streaming, done, error }

class ChatMessage extends Equatable {
  final String id;
  final MessageRole role;
  final String content;
  final MessageState state;
  final DateTime timestamp;
  final String? taskId;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.state = MessageState.done,
    required this.timestamp,
    this.taskId,
  });

  @override
  List<Object?> get props =>
      [id, role, content, state, timestamp, taskId];

  ChatMessage copyWith({
    String? id,
    MessageRole? role,
    String? content,
    MessageState? state,
    DateTime? timestamp,
    String? taskId,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      content: content ?? this.content,
      state: state ?? this.state,
      timestamp: timestamp ?? this.timestamp,
      taskId: taskId ?? this.taskId,
    );
  }
}

// ─── Project Models ───────────────────────────────────────────────────────────

class Project extends Equatable {
  final String id;
  final String name;
  final String? workspacePath;
  final String? gitRemote;
  final DateTime createdAt;
  final int taskCount;
  final String? lastActivity;

  const Project({
    required this.id,
    required this.name,
    this.workspacePath,
    this.gitRemote,
    required this.createdAt,
    this.taskCount = 0,
    this.lastActivity,
  });

  @override
  List<Object?> get props =>
      [id, name, workspacePath, gitRemote, createdAt, taskCount];
}

// ─── Memory Models ────────────────────────────────────────────────────────────

class MemoryEntry extends Equatable {
  final String id;
  final String summary;
  final String? projectId;
  final String? sourceTaskId;
  final DateTime createdAt;
  final DateTime lastReferencedAt;
  final List<String> tags;
  final double relevanceScore;

  const MemoryEntry({
    required this.id,
    required this.summary,
    this.projectId,
    this.sourceTaskId,
    required this.createdAt,
    required this.lastReferencedAt,
    this.tags = const [],
    this.relevanceScore = 1.0,
  });

  @override
  List<Object?> get props =>
      [id, summary, projectId, sourceTaskId, createdAt, lastReferencedAt];
}

// ─── Rule Models ──────────────────────────────────────────────────────────────

enum RuleTrigger { fileChange, folderWatch, clipboardContent, scheduled, manual }

class Rule extends Equatable {
  final String id;
  final String name;
  final String description;
  final RuleTrigger trigger;
  final String triggerPattern;
  final String action;
  final int priority;
  final bool enabled;
  final int matchCount;

  const Rule({
    required this.id,
    required this.name,
    required this.description,
    required this.trigger,
    required this.triggerPattern,
    required this.action,
    required this.priority,
    this.enabled = true,
    this.matchCount = 0,
  });

  @override
  List<Object?> get props =>
      [id, name, description, trigger, triggerPattern, action, priority, enabled];
}

// ─── Skill Models ─────────────────────────────────────────────────────────────

class Skill extends Equatable {
  final String id;
  final String name;
  final String version;
  final String description;
  final List<String> permissions;
  final List<String> tools;
  final bool enabled;
  final String domain;
  final int usageCount;

  const Skill({
    required this.id,
    required this.name,
    required this.version,
    required this.description,
    required this.permissions,
    required this.tools,
    this.enabled = true,
    required this.domain,
    this.usageCount = 0,
  });

  @override
  List<Object?> get props =>
      [id, name, version, description, permissions, tools, enabled, domain];
}

// ─── Settings Models ──────────────────────────────────────────────────────────

class ApiModelVariant extends Equatable {
  final String id;           // e.g. 'claude-sonnet-4-5'
  final String displayName;  // e.g. 'Claude Sonnet 4.5'
  final String role;         // e.g. 'Planning / Coding'
  final bool isPrimary;

  const ApiModelVariant({
    required this.id,
    required this.displayName,
    required this.role,
    this.isPrimary = false,
  });

  @override
  List<Object?> get props => [id, displayName, role, isPrimary];
}

class ApiKeyEntry extends Equatable {
  final String id;
  final String provider;       // e.g. 'Anthropic'
  final String providerKey;    // e.g. 'anthropic' (slug)
  final String logoLabel;      // Short icon label
  final List<ApiModelVariant> models;
  final String? selectedModelId;
  final bool configured;
  final String? maskedKey;     // e.g. 'sk-ant-...••••1234'
  final DateTime? lastUsed;

  const ApiKeyEntry({
    required this.id,
    required this.provider,
    required this.providerKey,
    required this.logoLabel,
    required this.models,
    this.selectedModelId,
    required this.configured,
    this.maskedKey,
    this.lastUsed,
  });

  ApiModelVariant? get selectedModel =>
      selectedModelId == null
          ? (models.isNotEmpty
              ? models.firstWhere((m) => m.isPrimary, orElse: () => models.first)
              : null)
          : models.where((m) => m.id == selectedModelId).isNotEmpty
              ? models.firstWhere((m) => m.id == selectedModelId)
              : (models.isNotEmpty ? models.first : null);

  ApiKeyEntry copyWith({
    String? id,
    String? provider,
    String? providerKey,
    String? logoLabel,
    List<ApiModelVariant>? models,
    Object? selectedModelId = _sentinel,
    bool? configured,
    Object? maskedKey = _sentinel,
    Object? lastUsed = _sentinel,
  }) {
    return ApiKeyEntry(
      id: id ?? this.id,
      provider: provider ?? this.provider,
      providerKey: providerKey ?? this.providerKey,
      logoLabel: logoLabel ?? this.logoLabel,
      models: models ?? this.models,
      selectedModelId: identical(selectedModelId, _sentinel)
          ? this.selectedModelId
          : selectedModelId as String?,
      configured: configured ?? this.configured,
      maskedKey: identical(maskedKey, _sentinel) ? this.maskedKey : maskedKey as String?,
      lastUsed: identical(lastUsed, _sentinel) ? this.lastUsed : lastUsed as DateTime?,
    );
  }

  @override
  List<Object?> get props => [id, provider, configured, selectedModelId, maskedKey, lastUsed];
}

// Top-level sentinel for nullable copyWith fields
const _sentinel = Object();
