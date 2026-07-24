import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/providers.dart';
import '../chat/screens/chat_screen.dart';
import '../timeline/screens/timeline_screen.dart';
import '../workspace/screens/workspace_screen.dart';
import '../memory/screens/memory_screen.dart';
import '../settings/screens/settings_screen.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = ref.watch(selectedNavIndexProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgBase,
      body: Row(
        children: [
          // Left sidebar
          const _AppSidebar(),
          // Vertical divider
          const VerticalDivider(width: 1, thickness: 1),
          // Main content
          Expanded(
            child: IndexedStack(
              index: selectedIndex,
              children: const [
                ChatScreen(),
                TimelineScreen(),
                WorkspaceScreen(),
                MemoryScreen(),
                SettingsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sidebar ──────────────────────────────────────────────────────────────────

class _AppSidebar extends ConsumerWidget {
  const _AppSidebar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = ref.watch(selectedNavIndexProvider);

    return Container(
      width: 220,
      color: AppTheme.sidebarBg,
      child: Column(
        children: [
          // Logo / brand
          const _SidebarHeader(),
          const SizedBox(height: 8),
          // Project selector
          const _ProjectSelector(),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'NAVIGATION',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppTheme.textMuted,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Nav items
          _NavItem(
            index: 0,
            icon: Icons.chat_bubble_outline_rounded,
            activeIcon: Icons.chat_bubble_rounded,
            label: 'Chat',
            selected: selectedIndex == 0,
            badge: 0,
          ),
          _NavItem(
            index: 1,
            icon: Icons.timeline_outlined,
            activeIcon: Icons.timeline_rounded,
            label: 'Timeline',
            selected: selectedIndex == 1,
            badge: 2, // active tasks
          ),
          _NavItem(
            index: 2,
            icon: Icons.folder_outlined,
            activeIcon: Icons.folder_rounded,
            label: 'Workspace',
            selected: selectedIndex == 2,
            badge: 0,
          ),
          _NavItem(
            index: 3,
            icon: Icons.memory_outlined,
            activeIcon: Icons.memory_rounded,
            label: 'Memory',
            selected: selectedIndex == 3,
            badge: 0,
          ),
          const Spacer(),
          const Divider(),
          _NavItem(
            index: 4,
            icon: Icons.settings_outlined,
            activeIcon: Icons.settings_rounded,
            label: 'Settings',
            selected: selectedIndex == 4,
            badge: 0,
          ),
          const SizedBox(height: 8),
          // Status indicator
          const _ConnectionStatus(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: AppTheme.accentGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.hub_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          Text(
            'Anant',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.accentSuccess.withOpacity(0.12),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppTheme.accentSuccess.withOpacity(0.3)),
            ),
            child: Text(
              'MVP',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.accentSuccess,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectSelector extends ConsumerWidget {
  const _ProjectSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedProject = ref.watch(selectedProjectProvider);
    final projects = ref.watch(projectsProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.bgElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: DropdownButton<String>(
          value: selectedProject?.id,
          isExpanded: true,
          underline: const SizedBox(),
          dropdownColor: AppTheme.bgCard,
          icon: const Icon(Icons.unfold_more_rounded,
              color: AppTheme.textMuted, size: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          items: projects
              .map(
                (p) => DropdownMenuItem(
                  value: p.id,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        p.name,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppTheme.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${p.taskCount} tasks',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          onChanged: (id) {
            final p = projects.firstWhere((p) => p.id == id);
            ref.read(selectedProjectProvider.notifier).state = p;
          },
        ),
      ),
    );
  }
}

class _NavItem extends ConsumerWidget {
  final int index;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badge;

  const _NavItem({
    required this.index,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.badge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: InkWell(
        onTap: () => ref.read(selectedNavIndexProvider.notifier).state = index,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.accentPrimary.withOpacity(0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 18,
                color: selected
                    ? AppTheme.accentPrimary
                    : AppTheme.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected
                        ? AppTheme.accentPrimary
                        : AppTheme.textSecondary,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (badge > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.accentPrimary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badge',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionStatus extends StatelessWidget {
  const _ConnectionStatus();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppTheme.accentSuccess,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.accentSuccess.withOpacity(0.5),
                  blurRadius: 4,
                ),
              ],
            ),
          )
              .animate(onPlay: (c) => c.repeat())
              .shimmer(duration: 2.seconds, color: AppTheme.accentSuccess),
          const SizedBox(width: 8),
          Text(
            'Backend connected',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
