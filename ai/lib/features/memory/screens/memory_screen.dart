import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';

class MemoryScreen extends ConsumerWidget {
  const MemoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(filteredMemoryProvider);
    final searchQuery = ref.watch(memorySearchProvider);

    return Column(
      children: [
        // Top bar
        _MemoryTopBar(searchQuery: searchQuery, ref: ref),
        const Divider(height: 1),
        // Stats bar
        _MemoryStatsBar(total: ref.watch(memoryProvider).length),
        const Divider(height: 1),
        // Content
        Expanded(
          child: entries.isEmpty
              ? const _EmptyMemoryState()
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: entries.length,
                  itemBuilder: (ctx, i) {
                    return _MemoryCard(
                      key: ValueKey(entries[i].id),
                      entry: entries[i],
                      onDelete: () =>
                          ref.read(memoryProvider.notifier).deleteEntry(entries[i].id),
                    ).animate().fadeIn(
                          duration: 200.ms,
                          delay: (i * 40).ms,
                        );
                  },
                ),
        ),
      ],
    );
  }
}

// ─── Top Bar ─────────────────────────────────────────────────────────────────

class _MemoryTopBar extends StatelessWidget {
  final String searchQuery;
  final WidgetRef ref;

  const _MemoryTopBar({required this.searchQuery, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      color: AppTheme.bgSurface,
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Memory', style: Theme.of(context).textTheme.titleMedium),
              Text(
                'Long-term knowledge store',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppTheme.accentInfo),
              ),
            ],
          ),
          const Spacer(),
          // Search field
          SizedBox(
            width: 260,
            height: 36,
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search memories...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: AppTheme.textMuted,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppTheme.borderSubtle),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppTheme.borderSubtle),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: AppTheme.accentPrimary, width: 1.5),
                ),
                filled: true,
                fillColor: AppTheme.bgElevated,
              ),
              style: Theme.of(context).textTheme.bodyMedium,
              onChanged: (v) =>
                  ref.read(memorySearchProvider.notifier).state = v,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stats Bar ────────────────────────────────────────────────────────────────

class _MemoryStatsBar extends StatelessWidget {
  final int total;
  const _MemoryStatsBar({required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      color: AppTheme.bgSurface,
      child: Row(
        children: [
          _StatChip(
            label: '$total entries',
            icon: Icons.memory_rounded,
            color: AppTheme.accentPrimary,
          ),
          const SizedBox(width: 12),
          _StatChip(
            label: 'RAG-indexed',
            icon: Icons.hub_rounded,
            color: AppTheme.accentInfo,
          ),
          const SizedBox(width: 12),
          _StatChip(
            label: 'Session + Long-term',
            icon: Icons.layers_rounded,
            color: AppTheme.accentSuccess,
          ),
          const Spacer(),
          Text(
            'Tap × to remove an entry',
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _StatChip({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

// ─── Memory Card ─────────────────────────────────────────────────────────────

class _MemoryCard extends StatefulWidget {
  final MemoryEntry entry;
  final VoidCallback onDelete;

  const _MemoryCard({super.key, required this.entry, required this.onDelete});

  @override
  State<_MemoryCard> createState() => _MemoryCardState();
}

class _MemoryCardState extends State<_MemoryCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final relevanceColor = _relevanceColor(entry.relevanceScore);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: _hovered ? AppTheme.bgElevated : AppTheme.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered ? AppTheme.borderDefault : AppTheme.borderSubtle,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    // Relevance badge
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: relevanceColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                            color: relevanceColor.withOpacity(0.3)),
                      ),
                      child: Text(
                        '${(entry.relevanceScore * 100).toStringAsFixed(0)}%',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: relevanceColor,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (entry.projectId != null)
                      _TagChip(
                        label: 'project-scoped',
                        color: AppTheme.accentSecondary,
                      )
                    else
                      _TagChip(
                        label: 'global',
                        color: AppTheme.accentWarning,
                      ),
                    const Spacer(),
                    // Delete button
                    AnimatedOpacity(
                      opacity: _hovered ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 150),
                      child: IconButton(
                        onPressed: widget.onDelete,
                        icon: const Icon(Icons.close_rounded),
                        iconSize: 16,
                        color: AppTheme.textMuted,
                        tooltip: 'Remove memory',
                        style: IconButton.styleFrom(
                          minimumSize: const Size(28, 28),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Summary text
                Text(
                  entry.summary,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        height: 1.6,
                      ),
                ),
                const SizedBox(height: 12),
                // Tags
                if (entry.tags.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: entry.tags
                        .map((tag) => _TagChip(
                              label: '#$tag',
                              color: AppTheme.textMuted,
                            ))
                        .toList(),
                  ),
                const SizedBox(height: 10),
                // Footer
                Row(
                  children: [
                    Icon(Icons.access_time_rounded,
                        size: 12, color: AppTheme.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      'Created ${_formatDate(entry.createdAt)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.refresh_rounded,
                        size: 12, color: AppTheme.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      'Referenced ${_formatDate(entry.lastReferencedAt)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    if (entry.sourceTaskId != null) ...[
                      const Spacer(),
                      Icon(Icons.link_rounded,
                          size: 12, color: AppTheme.accentPrimary),
                      const SizedBox(width: 4),
                      Text(
                        'Source: ${entry.sourceTaskId}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppTheme.accentPrimary,
                            ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _relevanceColor(double score) {
    if (score >= 0.9) return AppTheme.accentSuccess;
    if (score >= 0.7) return AppTheme.accentWarning;
    return AppTheme.accentDanger;
  }

  String _formatDate(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return '${diff.inMinutes}m ago';
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final Color color;

  const _TagChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontSize: 11,
            ),
      ),
    );
  }
}

// ─── Empty State ─────────────────────────────────────────────────────────────

class _EmptyMemoryState extends StatelessWidget {
  const _EmptyMemoryState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.accentInfo.withOpacity(0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.accentInfo.withOpacity(0.3)),
            ),
            child: const Icon(Icons.memory_rounded,
                color: AppTheme.accentInfo, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            'No memories yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Memories are created automatically after tasks complete.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
