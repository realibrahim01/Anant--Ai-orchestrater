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

  String get apiValue {
    switch (this) {
      case TaskStatus.created:     return 'created';
      case TaskStatus.ruleCheck:   return 'rule_check';
      case TaskStatus.intent:      return 'intent';
      case TaskStatus.context:     return 'context';
      case TaskStatus.memory:      return 'memory';
      case TaskStatus.plan:        return 'plan';
      case TaskStatus.skillSelect: return 'skill_select';
      case TaskStatus.route:       return 'route';
      case TaskStatus.execute:     return 'execute';
      case TaskStatus.verify:      return 'verify';
      case TaskStatus.done:        return 'done';
      case TaskStatus.failed:      return 'failed';
    }
  }

  bool get isTerminal => this == TaskStatus.done || this == TaskStatus.failed;
  bool get isActive => !isTerminal && this != TaskStatus.created;

  static TaskStatus fromApi(String value) {
    switch (value) {
      case 'created':      return TaskStatus.created;
      case 'rule_check':   return TaskStatus.ruleCheck;
      case 'intent':       return TaskStatus.intent;
      case 'context':      return TaskStatus.context;
      case 'memory':       return TaskStatus.memory;
      case 'plan':         return TaskStatus.plan;
      case 'skill_select': return TaskStatus.skillSelect;
      case 'route':        return TaskStatus.route;
      case 'execute':      return TaskStatus.execute;
      case 'verify':       return TaskStatus.verify;
      case 'done':         return TaskStatus.done;
      case 'failed':       return TaskStatus.failed;
      default:             return TaskStatus.created;
    }
  }
}

enum VerificationVerdict { pass, fail, pending }

extension VerificationVerdictX on VerificationVerdict {
  String get apiValue {
    switch (this) {
      case VerificationVerdict.pass:    return 'pass';
      case VerificationVerdict.fail:    return 'fail';
      case VerificationVerdict.pending: return 'pending';
    }
  }

  static VerificationVerdict fromApi(String? value) {
    switch (value) {
      case 'pass':    return VerificationVerdict.pass;
      case 'fail':    return VerificationVerdict.fail;
      default:        return VerificationVerdict.pending;
    }
  }
}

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

  factory TaskStep.fromJson(Map<String, dynamic> json) {
    return TaskStep(
      id: json['id'] as String,
      skillName: json['skill_name'] as String? ?? json['skillName'] as String? ?? '',
      description: json['description'] as String? ?? '',
      verdict: VerificationVerdictX.fromApi(json['verification_verdict'] as String?),
      evidence: json['evidence'] as String?,
      retryCount: json['retry_count'] as int? ?? json['retryCount'] as int? ?? 0,
      duration: json['duration_seconds'] != null
          ? Duration(seconds: (json['duration_seconds'] as num).toInt())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'skill_name': skillName,
    'description': description,
    'verification_verdict': verdict.apiValue,
    if (evidence != null) 'evidence': evidence,
    'retry_count': retryCount,
    if (duration != null) 'duration_seconds': duration!.inSeconds,
  };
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

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String,
      projectId: json['project_id'] as String? ?? json['projectId'] as String? ?? '',
      requestText: json['request_text'] as String? ?? json['requestText'] as String? ?? '',
      status: TaskStatusLabel.fromApi(json['status'] as String? ?? 'created'),
      steps: (json['steps'] as List<dynamic>?)
          ?.map((s) => TaskStep.fromJson(s as Map<String, dynamic>))
          .toList() ?? [],
      domain: json['domain'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String? ?? json['createdAt'] as String? ?? DateTime.now().toIso8601String()),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : json['completedAt'] != null
              ? DateTime.parse(json['completedAt'] as String)
              : null,
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'project_id': projectId,
    'request_text': requestText,
    'status': status.apiValue,
    'steps': steps.map((s) => s.toJson()).toList(),
    if (domain != null) 'domain': domain,
    'created_at': createdAt.toIso8601String(),
    if (completedAt != null) 'completed_at': completedAt!.toIso8601String(),
    'metadata': metadata,
  };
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

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final roleStr = json['role'] as String? ?? 'assistant';
    final role = roleStr == 'user'
        ? MessageRole.user
        : roleStr == 'system'
            ? MessageRole.system
            : MessageRole.assistant;
    return ChatMessage(
      id: json['id'] as String,
      role: role,
      content: json['content'] as String? ?? '',
      state: MessageState.done,
      timestamp: DateTime.parse(json['timestamp'] as String? ?? DateTime.now().toIso8601String()),
      taskId: json['task_id'] as String? ?? json['taskId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role.name,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    if (taskId != null) 'task_id': taskId,
  };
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

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      workspacePath: json['workspace_path'] as String? ?? json['workspacePath'] as String?,
      gitRemote: json['git_remote'] as String? ?? json['gitRemote'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String? ?? json['createdAt'] as String? ?? DateTime.now().toIso8601String()),
      taskCount: json['task_count'] as int? ?? json['taskCount'] as int? ?? 0,
      lastActivity: json['last_activity'] as String? ?? json['lastActivity'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (workspacePath != null) 'workspace_path': workspacePath,
    if (gitRemote != null) 'git_remote': gitRemote,
    'created_at': createdAt.toIso8601String(),
    'task_count': taskCount,
    if (lastActivity != null) 'last_activity': lastActivity,
  };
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

  factory MemoryEntry.fromJson(Map<String, dynamic> json) {
    return MemoryEntry(
      id: json['id'] as String,
      summary: json['summary'] as String? ?? '',
      projectId: json['project_id'] as String? ?? json['projectId'] as String?,
      sourceTaskId: json['source_task_id'] as String? ?? json['sourceTaskId'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String? ?? json['createdAt'] as String? ?? DateTime.now().toIso8601String()),
      lastReferencedAt: DateTime.parse(json['last_referenced_at'] as String? ?? json['lastReferencedAt'] as String? ?? DateTime.now().toIso8601String()),
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
      relevanceScore: (json['relevance_score'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'summary': summary,
    if (projectId != null) 'project_id': projectId,
    if (sourceTaskId != null) 'source_task_id': sourceTaskId,
    'created_at': createdAt.toIso8601String(),
    'last_referenced_at': lastReferencedAt.toIso8601String(),
    'tags': tags,
    'relevance_score': relevanceScore,
  };
}

// ─── Rule Models ──────────────────────────────────────────────────────────────

enum RuleTrigger { fileChange, folderWatch, clipboardContent, scheduled, manual }

extension RuleTriggerX on RuleTrigger {
  String get apiValue {
    switch (this) {
      case RuleTrigger.fileChange:       return 'file_change';
      case RuleTrigger.folderWatch:      return 'folder_watch';
      case RuleTrigger.clipboardContent: return 'clipboard_content';
      case RuleTrigger.scheduled:        return 'scheduled';
      case RuleTrigger.manual:           return 'manual';
    }
  }

  static RuleTrigger fromApi(String? value) {
    switch (value) {
      case 'file_change':       return RuleTrigger.fileChange;
      case 'folder_watch':      return RuleTrigger.folderWatch;
      case 'clipboard_content': return RuleTrigger.clipboardContent;
      case 'scheduled':         return RuleTrigger.scheduled;
      default:                  return RuleTrigger.manual;
    }
  }
}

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

  factory Rule.fromJson(Map<String, dynamic> json) {
    final triggerJson = json['trigger_json'] ?? json['triggerJson'];
    final triggerType = triggerJson is Map
        ? triggerJson['type'] as String?
        : triggerJson as String?;
    final pattern = triggerJson is Map
        ? (triggerJson['pattern'] as String? ?? '')
        : (json['trigger_pattern'] as String? ?? '');

    return Rule(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      trigger: RuleTriggerX.fromApi(triggerType),
      triggerPattern: pattern,
      action: (json['action_json'] is Map
          ? (json['action_json'] as Map)['skill'] as String? ?? ''
          : json['action'] as String? ?? ''),
      priority: json['priority'] as int? ?? 5,
      enabled: json['enabled'] as bool? ?? true,
      matchCount: json['match_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'trigger_json': {'type': trigger.apiValue, 'pattern': triggerPattern},
    'action_json': {'skill': action},
    'priority': priority,
    'enabled': enabled,
  };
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

  factory Skill.fromJson(Map<String, dynamic> json) {
    final manifest = json['manifest_json'] as Map<String, dynamic>?;
    return Skill(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      version: json['version'] as String? ?? '1.0.0',
      description: manifest?['description'] as String? ?? json['description'] as String? ?? '',
      permissions: (manifest?['permissions'] as List<dynamic>?)?.map((e) => e as String).toList()
          ?? (json['permissions'] as List<dynamic>?)?.map((e) => e as String).toList()
          ?? [],
      tools: (manifest?['tools'] as List<dynamic>?)?.map((e) => e as String).toList()
          ?? (json['tools'] as List<dynamic>?)?.map((e) => e as String).toList()
          ?? [],
      enabled: json['enabled'] as bool? ?? true,
      domain: manifest?['domain'] as String? ?? json['domain'] as String? ?? 'general',
      usageCount: json['usage_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'version': version,
    'enabled': enabled,
    'manifest_json': {
      'description': description,
      'permissions': permissions,
      'tools': tools,
      'domain': domain,
    },
  };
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

  factory ApiModelVariant.fromJson(Map<String, dynamic> json) {
    return ApiModelVariant(
      id: json['id'] as String,
      displayName: json['display_name'] as String? ?? json['displayName'] as String? ?? '',
      role: json['role'] as String? ?? '',
      isPrimary: json['is_primary'] as bool? ?? json['isPrimary'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'role': role,
    'is_primary': isPrimary,
  };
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

// ─── WebSocket Event Models ───────────────────────────────────────────────────

/// Stage-transition event streamed from backend over WebSocket.
class TaskStageEvent {
  final String taskId;
  final TaskStatus stage;
  final String? message;
  final TaskStep? step;
  final DateTime timestamp;

  const TaskStageEvent({
    required this.taskId,
    required this.stage,
    this.message,
    this.step,
    required this.timestamp,
  });

  factory TaskStageEvent.fromJson(Map<String, dynamic> json) {
    return TaskStageEvent(
      taskId: json['task_id'] as String? ?? json['taskId'] as String? ?? '',
      stage: TaskStatusLabel.fromApi(json['stage'] as String? ?? 'created'),
      message: json['message'] as String?,
      step: json['step'] != null
          ? TaskStep.fromJson(json['step'] as Map<String, dynamic>)
          : null,
      timestamp: DateTime.parse(
        json['timestamp'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }
}

/// Auth token response from login endpoint.
class AuthTokens {
  final String accessToken;
  final String? refreshToken;

  const AuthTokens({required this.accessToken, this.refreshToken});

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: json['access_token'] as String? ?? json['accessToken'] as String? ?? '',
      refreshToken: json['refresh_token'] as String? ?? json['refreshToken'] as String?,
    );
  }
}
