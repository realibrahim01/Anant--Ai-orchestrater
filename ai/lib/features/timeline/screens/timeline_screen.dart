import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import 'package:timeago/timeago.dart' as timeago;

class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    final selectedTask = ref.watch(selectedTaskProvider);

    return Row(
      children: [
        // Task list (left panel)
        SizedBox(
          width: 300,
          child: Column(
            children: [
              _TimelineTopBar(),
              const Divider(height: 1),
              Expanded(
                child: tasks.isEmpty
                    ? const _EmptyTaskList()
                    : ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: tasks.length,
                        itemBuilder: (ctx, i) {
                          final task = tasks[i];
                          final isSelected = selectedTask?.id == task.id;
                          return _TaskListItem(
                            key: ValueKey(task.id),
                            task: task,
                            isSelected: isSelected,
                            onTap: () {
                              ref.read(selectedTaskProvider.notifier).state =
                                  task;
                            },
                          ).animate().fadeIn(
                            duration: 200.ms,
                            delay: Duration(milliseconds: i * 30),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        // Vertical divider
        const VerticalDivider(width: 1),
        // Task detail (right panel)
        Expanded(
          child: selectedTask == null
              ? const _TaskDetailPlaceholder()
              : _TaskDetail(task: selectedTask),
        ),
      ],
    );
  }
}

class _TimelineTopBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    final activeTasks =
        tasks.where((t) => !t.status.isTerminal).length;

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: AppTheme.bgSurface,
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Timeline', style: Theme.of(context).textTheme.titleMedium),
              Text(
                '${tasks.length} tasks · $activeTasks active',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppTheme.textMuted),
              ),
            ],
          ),
          const Spacer(),
          if (activeTasks > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accentPrimary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
                border:
                    Border.all(color: AppTheme.accentPrimary.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: AppTheme.accentPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$activeTasks running',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppTheme.accentPrimary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TaskListItem extends StatelessWidget {
  final Task task;
  final bool isSelected;
  final VoidCallback onTap;

  const _TaskListItem({
    super.key,
    required this.task,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.accentPrimary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppTheme.accentPrimary.withOpacity(0.4)
                : Colors.transparent,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatusIcon(status: task.status),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.requestText,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _DomainBadge(domain: task.domain ?? 'chat'),
                      const SizedBox(width: 6),
                      Text(
                        timeago.format(task.createdAt),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final TaskStatus status;

  const _StatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    bool animate = false;

    switch (status) {
      case TaskStatus.done:
        color = AppTheme.accentSuccess;
        icon = Icons.check_circle_rounded;
      case TaskStatus.failed:
        color = AppTheme.accentDanger;
        icon = Icons.error_rounded;
      default:
        color = AppTheme.accentPrimary;
        icon = Icons.pending_rounded;
        animate = true;
    }

    final widget = Icon(icon, color: color, size: 18);
    if (!animate) return widget;
    return widget
        .animate(onPlay: (c) => c.repeat())
        .shimmer(duration: 1.5.seconds, color: color.withOpacity(0.5));
  }
}

class _DomainBadge extends StatelessWidget {
  final String domain;

  const _DomainBadge({required this.domain});

  static const _colors = {
    'coding': AppTheme.accentSecondary,
    'browser': AppTheme.accentInfo,
    'website': AppTheme.accentWarning,
    'windows': Color(0xFFB278EA),
    'chat': AppTheme.textMuted,
  };

  @override
  Widget build(BuildContext context) {
    final color = _colors[domain] ?? AppTheme.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        domain,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ─── Task Detail ──────────────────────────────────────────────────────────────

class _TaskDetail extends StatelessWidget {
  final Task task;

  const _TaskDetail({required this.task});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(20),
          color: AppTheme.bgSurface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _StatusIcon(status: task.status),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      task.requestText,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  _StatusChip(status: task.status),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _DomainBadge(domain: task.domain ?? 'chat'),
                  const SizedBox(width: 12),
                  Icon(Icons.schedule_rounded,
                      size: 12, color: AppTheme.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    'Started ${timeago.format(task.createdAt)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (task.completedAt != null) ...[
                    const SizedBox(width: 12),
                    Icon(Icons.timer_outlined,
                        size: 12, color: AppTheme.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      _duration(task.createdAt, task.completedAt!),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Pipeline stages
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            'PIPELINE STAGES',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              color: AppTheme.textMuted,
            ),
          ),
        ),
        _PipelineStages(status: task.status),
        const Divider(height: 1),
        // Steps
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            'EXECUTION STEPS',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              color: AppTheme.textMuted,
            ),
          ),
        ),
        Expanded(
          child: task.steps.isEmpty
              ? Center(
                  child: Text(
                    'No steps yet',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: task.steps.length,
                  itemBuilder: (ctx, i) {
                    final isLast = i == task.steps.length - 1;
                    return _StepItem(
                      key: ValueKey(task.steps[i].id),
                      step: task.steps[i],
                      stepNumber: i + 1,
                      isLast: isLast,
                    ).animate().fadeIn(
                      duration: 200.ms,
                      delay: Duration(milliseconds: i * 50),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _duration(DateTime start, DateTime end) {
    final d = end.difference(start);
    if (d.inMinutes < 1) return '${d.inSeconds}s';
    return '${d.inMinutes}m ${d.inSeconds % 60}s';
  }
}

class _StatusChip extends StatelessWidget {
  final TaskStatus status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      TaskStatus.done => (AppTheme.accentSuccess, 'DONE'),
      TaskStatus.failed => (AppTheme.accentDanger, 'FAILED'),
      TaskStatus.execute => (AppTheme.accentPrimary, 'RUNNING'),
      _ => (AppTheme.accentWarning, status.label.toUpperCase()),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _PipelineStages extends StatelessWidget {
  final TaskStatus status;

  static const _stages = [
    TaskStatus.ruleCheck,
    TaskStatus.intent,
    TaskStatus.context,
    TaskStatus.memory,
    TaskStatus.plan,
    TaskStatus.skillSelect,
    TaskStatus.route,
    TaskStatus.execute,
    TaskStatus.verify,
    TaskStatus.done,
  ];

  const _PipelineStages({required this.status});

  @override
  Widget build(BuildContext context) {
    final currentIdx = _stages.indexOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Wrap(
        spacing: 4,
        runSpacing: 8,
        children: _stages.asMap().entries.map((entry) {
          final i = entry.key;
          final stage = entry.value;
          final isPast = status == TaskStatus.done || (currentIdx >= 0 && i < currentIdx);
          final isCurrent = stage == status && !status.isTerminal;
          final isFailed = status == TaskStatus.failed && stage == TaskStatus.verify;

          Color bg;
          Color border;
          Color textColor;

          if (isFailed) {
            bg = AppTheme.accentDanger.withOpacity(0.12);
            border = AppTheme.accentDanger.withOpacity(0.4);
            textColor = AppTheme.accentDanger;
          } else if (isCurrent) {
            bg = AppTheme.accentPrimary.withOpacity(0.15);
            border = AppTheme.accentPrimary.withOpacity(0.5);
            textColor = AppTheme.accentPrimary;
          } else if (isPast) {
            bg = AppTheme.accentSuccess.withOpacity(0.08);
            border = AppTheme.accentSuccess.withOpacity(0.25);
            textColor = AppTheme.accentSuccess;
          } else {
            bg = AppTheme.bgElevated;
            border = AppTheme.borderSubtle;
            textColor = AppTheme.textMuted;
          }

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isCurrent)
                  SizedBox(
                    width: 8,
                    height: 8,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: AppTheme.accentPrimary,
                    ),
                  )
                else if (isPast)
                  Icon(Icons.check_rounded, size: 10, color: textColor)
                else if (isFailed)
                  Icon(Icons.close_rounded, size: 10, color: textColor),
                if (isCurrent || isPast || isFailed) const SizedBox(width: 4),
                Text(
                  stage.label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: textColor,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  final TaskStep step;
  final int stepNumber;
  final bool isLast;

  const _StepItem({
    super.key,
    required this.step,
    required this.stepNumber,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final (verdictColor, verdictIcon) = switch (step.verdict) {
      VerificationVerdict.pass => (AppTheme.accentSuccess, Icons.check_circle_rounded),
      VerificationVerdict.fail => (AppTheme.accentDanger, Icons.cancel_rounded),
      VerificationVerdict.pending => (AppTheme.textMuted, Icons.radio_button_unchecked_rounded),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline line
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Icon(verdictIcon, size: 18, color: verdictColor),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppTheme.borderSubtle,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Step content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: step.verdict == VerificationVerdict.fail
                        ? AppTheme.accentDanger.withOpacity(0.3)
                        : AppTheme.borderSubtle,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.bgElevated,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            step.skillName,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              color: AppTheme.accentInfo,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (step.duration != null)
                          Text(
                            '${step.duration!.inSeconds}s',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(fontSize: 10),
                          ),
                        if (step.retryCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accentWarning.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${step.retryCount} retries',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppTheme.accentWarning,
                                    fontSize: 10,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      step.description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (step.evidence != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: verdictColor.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: verdictColor.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded,
                                size: 12, color: verdictColor),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                step.evidence!,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: verdictColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskDetailPlaceholder extends StatelessWidget {
  const _TaskDetailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.timeline_rounded,
              size: 48, color: AppTheme.textDisabled),
          const SizedBox(height: 12),
          Text('Select a task to view its timeline',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textMuted)),
        ],
      ),
    );
  }
}

class _EmptyTaskList extends StatelessWidget {
  const _EmptyTaskList();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.task_alt_rounded,
              size: 36, color: AppTheme.textDisabled),
          const SizedBox(height: 8),
          Text('No tasks yet',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppTheme.textMuted)),
        ],
      ),
    );
  }
}
