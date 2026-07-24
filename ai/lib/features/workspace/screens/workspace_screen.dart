import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';

class WorkspaceScreen extends ConsumerStatefulWidget {
  const WorkspaceScreen({super.key});

  @override
  ConsumerState<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends ConsumerState<WorkspaceScreen> {
  String? _expandedFolder;

  final _mockFileTree = {
    'src/': {
      'components/': ['Button.tsx', 'Input.tsx', 'Modal.tsx', 'Card.tsx'],
      'features/': {
        'checkout/': ['CheckoutPage.tsx', 'checkout.types.ts', 'useCart.ts'],
        'auth/': ['LoginPage.tsx', 'auth.service.ts'],
        'dashboard/': ['Dashboard.tsx', 'widgets/'],
      },
      'utils/': ['api.ts', 'format.ts', 'validation.ts'],
      'App.tsx': null,
      'main.tsx': null,
    },
    'public/': ['index.html', 'favicon.ico'],
    'package.json': null,
    'tsconfig.json': null,
    'vite.config.ts': null,
    '.env': null,
    '.gitignore': null,
  };

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(selectedProjectProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top bar
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          color: AppTheme.bgSurface,
          child: Row(
            children: [
              const Icon(Icons.folder_open_rounded,
                  size: 18, color: AppTheme.accentPrimary),
              const SizedBox(width: 8),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Workspace',
                      style: Theme.of(context).textTheme.titleMedium),
                  if (project?.workspacePath != null)
                    Text(
                      project!.workspacePath!,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppTheme.textMuted),
                    ),
                ],
              ),
              const Spacer(),
              _GitStatusBadge(),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.refresh_rounded,
                    size: 18, color: AppTheme.textSecondary),
                onPressed: () {},
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: Row(
            children: [
              // File tree
              SizedBox(
                width: 260,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Text(
                        'FILE EXPLORER',
                        style:
                            Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 8),
                        children: [
                          _FileTreeNode(
                              name: 'src/',
                              isFolder: true,
                              depth: 0,
                              children: [
                                _FileTreeNode(
                                    name: 'components/', isFolder: true, depth: 1),
                                _FileTreeNode(
                                    name: 'features/', isFolder: true, depth: 1, children: [
                                  _FileTreeNode(name: 'checkout/', isFolder: true, depth: 2, isModified: true),
                                  _FileTreeNode(name: 'auth/', isFolder: true, depth: 2),
                                  _FileTreeNode(name: 'dashboard/', isFolder: true, depth: 2),
                                ]),
                                _FileTreeNode(name: 'utils/', isFolder: true, depth: 1),
                                _FileTreeNode(name: 'App.tsx', isFolder: false, depth: 1),
                                _FileTreeNode(name: 'main.tsx', isFolder: false, depth: 1),
                              ]),
                          _FileTreeNode(
                              name: 'public/', isFolder: true, depth: 0),
                          _FileTreeNode(
                              name: 'package.json',
                              isFolder: false,
                              depth: 0),
                          _FileTreeNode(
                              name: 'tsconfig.json',
                              isFolder: false,
                              depth: 0),
                          _FileTreeNode(
                              name: 'vite.config.ts',
                              isFolder: false,
                              depth: 0,
                              isModified: true),
                          _FileTreeNode(
                              name: '.gitignore',
                              isFolder: false,
                              depth: 0),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              // Context/details panel
              Expanded(
                child: _WorkspaceDetailsPanel(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GitStatusBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.accentWarning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.accentWarning.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.commit_rounded,
              size: 12, color: AppTheme.accentWarning),
          const SizedBox(width: 4),
          Text(
            '3 modified',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppTheme.accentWarning,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _FileTreeNode extends StatefulWidget {
  final String name;
  final bool isFolder;
  final int depth;
  final bool isModified;
  final List<Widget>? children;

  const _FileTreeNode({
    required this.name,
    required this.isFolder,
    required this.depth,
    this.isModified = false,
    this.children,
  });

  @override
  State<_FileTreeNode> createState() => _FileTreeNodeState();
}

class _FileTreeNodeState extends State<_FileTreeNode> {
  bool _expanded = true;

  IconData get _fileIcon {
    if (widget.isFolder) return Icons.folder_rounded;
    if (widget.name.endsWith('.tsx') || widget.name.endsWith('.ts')) {
      return Icons.code_rounded;
    }
    if (widget.name.endsWith('.json')) return Icons.data_object_rounded;
    if (widget.name.endsWith('.md')) return Icons.article_rounded;
    if (widget.name.startsWith('.')) return Icons.settings_rounded;
    return Icons.insert_drive_file_outlined;
  }

  Color get _fileColor {
    if (widget.isFolder) return AppTheme.accentWarning;
    if (widget.name.endsWith('.tsx')) return AppTheme.accentSecondary;
    if (widget.name.endsWith('.ts')) return AppTheme.accentSecondary;
    if (widget.name.endsWith('.json')) return AppTheme.accentWarning;
    return AppTheme.textMuted;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            if (widget.isFolder) setState(() => _expanded = !_expanded);
          },
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: EdgeInsets.only(
              left: 8.0 + widget.depth * 14,
              right: 8,
              top: 4,
              bottom: 4,
            ),
            child: Row(
              children: [
                if (widget.isFolder)
                  Icon(
                    _expanded
                        ? Icons.expand_more_rounded
                        : Icons.chevron_right_rounded,
                    size: 14,
                    color: AppTheme.textMuted,
                  )
                else
                  const SizedBox(width: 14),
                const SizedBox(width: 4),
                Icon(_fileIcon, size: 14, color: _fileColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.name,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: widget.isModified
                          ? AppTheme.accentWarning
                          : AppTheme.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (widget.isModified)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppTheme.accentWarning,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (widget.isFolder && _expanded && widget.children != null)
          ...widget.children!,
      ],
    );
  }
}

class _WorkspaceDetailsPanel extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    final recentTasks = tasks.take(3).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CONTEXT SUMMARY',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.textMuted,
                letterSpacing: 1.2,
              )),
          const SizedBox(height: 12),
          _ContextCard(
            icon: Icons.build_rounded,
            title: 'Build Status',
            value: 'Passing',
            valueColor: AppTheme.accentSuccess,
            subtitle: 'tsc: 0 errors · ESLint: clean',
          ),
          const SizedBox(height: 8),
          _ContextCard(
            icon: Icons.commit_rounded,
            title: 'Git Status',
            value: 'main ↑3',
            valueColor: AppTheme.accentWarning,
            subtitle: '3 modified, 0 staged, 0 untracked',
          ),
          const SizedBox(height: 8),
          _ContextCard(
            icon: Icons.memory_rounded,
            title: 'Active Context',
            value: '~3.2k tokens',
            valueColor: AppTheme.accentPrimary,
            subtitle: 'checkout/, package.json, tsconfig.json',
          ),
          const SizedBox(height: 20),
          Text('RECENT TASKS',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.textMuted,
                letterSpacing: 1.2,
              )),
          const SizedBox(height: 8),
          ...recentTasks.map((t) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Row(
                children: [
                  Icon(
                    t.status == TaskStatus.done
                        ? Icons.check_circle_rounded
                        : t.status == TaskStatus.failed
                            ? Icons.error_rounded
                            : Icons.pending_rounded,
                    size: 14,
                    color: t.status == TaskStatus.done
                        ? AppTheme.accentSuccess
                        : t.status == TaskStatus.failed
                            ? AppTheme.accentDanger
                            : AppTheme.accentPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t.requestText,
                      style:
                          Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }
}

class _ContextCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color valueColor;
  final String subtitle;

  const _ContextCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.valueColor,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: valueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: valueColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: AppTheme.textMuted)),
                Text(subtitle,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: AppTheme.textSecondary, fontSize: 10)),
              ],
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
