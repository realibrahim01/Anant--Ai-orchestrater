import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  int _selectedSection = 0;

  static const _sections = [
    ('API Keys', Icons.key_rounded),
    ('Rules', Icons.rule_rounded),
    ('Skills', Icons.extension_rounded),
    ('Preferences', Icons.tune_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top bar
        _SettingsTopBar(),
        const Divider(height: 1),
        Expanded(
          child: Row(
            children: [
              // Settings sidebar
              _SettingsSidebar(
                sections: _sections,
                selected: _selectedSection,
                onSelect: (i) => setState(() => _selectedSection = i),
              ),
              const VerticalDivider(width: 1),
              // Content panel
              Expanded(
                child: IndexedStack(
                  index: _selectedSection,
                  children: const [
                    _ApiKeysPanel(),
                    _RulesPanel(),
                    _SkillsPanel(),
                    _PreferencesPanel(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Top Bar ─────────────────────────────────────────────────────────────────

class _SettingsTopBar extends StatelessWidget {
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
              Text('Settings', style: Theme.of(context).textTheme.titleMedium),
              Text(
                'API keys · Rules · Skills · Preferences',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppTheme.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Settings Sidebar ────────────────────────────────────────────────────────

class _SettingsSidebar extends StatelessWidget {
  final List<(String, IconData)> sections;
  final int selected;
  final ValueChanged<int> onSelect;

  const _SettingsSidebar({
    required this.sections,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      color: AppTheme.bgSurface,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          for (var i = 0; i < sections.length; i++)
            _SettingsSidebarItem(
              label: sections[i].$1,
              icon: sections[i].$2,
              selected: selected == i,
              onTap: () => onSelect(i),
            ),
        ],
      ),
    );
  }
}

class _SettingsSidebarItem extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SettingsSidebarItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_SettingsSidebarItem> createState() => _SettingsSidebarItemState();
}

class _SettingsSidebarItemState extends State<_SettingsSidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: widget.selected
                ? AppTheme.accentPrimary.withOpacity(0.12)
                : _hovered
                    ? AppTheme.bgElevated
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 16,
                color: widget.selected
                    ? AppTheme.accentPrimary
                    : AppTheme.textSecondary,
              ),
              const SizedBox(width: 10),
              Text(
                widget.label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: widget.selected
                          ? AppTheme.accentPrimary
                          : AppTheme.textSecondary,
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── API Keys Panel ──────────────────────────────────────────────────────────

class _ApiKeysPanel extends ConsumerWidget {
  const _ApiKeysPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(apiKeysProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: 'API Keys',
            subtitle:
                'Provider credentials for model routing — stored encrypted at rest (DPAPI). '
                'Each provider can have a preferred model selected for specific task types.',
            icon: Icons.key_rounded,
          ),
          const SizedBox(height: 8),
          // Info banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.accentInfo.withOpacity(0.07),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.accentInfo.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 15, color: AppTheme.accentInfo),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Keys are never sent to Anant servers. They are stored locally and injected only during tool execution.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppTheme.accentInfo.withOpacity(0.9)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < keys.length; i++)
            _ApiKeyCard(
              entry: keys[i],
              onSave: (rawKey) =>
                  ref.read(apiKeysProvider.notifier).updateKey(keys[i].id, rawKey),
              onRemove: () =>
                  ref.read(apiKeysProvider.notifier).removeKey(keys[i].id),
              onModelSelect: (modelId) =>
                  ref.read(apiKeysProvider.notifier).selectModel(keys[i].id, modelId),
            ).animate().fadeIn(duration: 200.ms, delay: (i * 60).ms),
        ],
      ),
    );
  }
}

// Provider brand colors
Color _providerColor(String providerKey) {
  switch (providerKey) {
    case 'anthropic':
      return const Color(0xFFD4915A);
    case 'openai':
      return const Color(0xFF74AA9C);
    case 'google':
      return const Color(0xFF4285F4);
    case 'openrouter':
      return const Color(0xFF9B59B6);
    case 'mistral':
      return const Color(0xFFFF7000);
    case 'groq':
      return const Color(0xFFF55036);
    default:
      return AppTheme.accentPrimary;
  }
}

class _ApiKeyCard extends StatefulWidget {
  final ApiKeyEntry entry;
  final ValueChanged<String> onSave;
  final VoidCallback onRemove;
  final ValueChanged<String> onModelSelect;

  const _ApiKeyCard({
    required this.entry,
    required this.onSave,
    required this.onRemove,
    required this.onModelSelect,
  });

  @override
  State<_ApiKeyCard> createState() => _ApiKeyCardState();
}

class _ApiKeyCardState extends State<_ApiKeyCard> {
  bool _editing = false;
  bool _showKey = false;
  bool _saving = false;
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_controller.text.trim().isEmpty) return;
    setState(() => _saving = true);
    await Future.delayed(const Duration(milliseconds: 400));
    widget.onSave(_controller.text.trim());
    _controller.clear();
    setState(() {
      _saving = false;
      _editing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final brandColor = _providerColor(entry.providerKey);
    final selectedModel = entry.selectedModel;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _editing
                ? brandColor.withOpacity(0.4)
                : entry.configured
                    ? brandColor.withOpacity(0.15)
                    : AppTheme.borderSubtle,
            width: _editing ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ───────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(
                children: [
                  // Provider logo badge
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: brandColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: brandColor.withOpacity(0.25)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      entry.logoLabel,
                      style: TextStyle(
                        fontFamily: 'GeistMono',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: brandColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Provider name + status
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              entry.provider,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(color: AppTheme.textPrimary),
                            ),
                            const SizedBox(width: 8),
                            _StatusChip(configured: entry.configured),
                          ],
                        ),
                        const SizedBox(height: 2),
                        if (entry.configured && entry.lastUsed != null)
                          Text(
                            'Last used ${_timeAgo(entry.lastUsed!)}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: AppTheme.textMuted),
                          )
                        else if (!entry.configured)
                          Text(
                            'No key configured',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: AppTheme.accentWarning),
                          ),
                      ],
                    ),
                  ),
                  // Action buttons
                  if (entry.configured && !_editing) ...[
                    _CardButton(
                      icon: Icons.delete_outline_rounded,
                      color: AppTheme.accentDanger,
                      tooltip: 'Remove key',
                      onTap: widget.onRemove,
                    ),
                    const SizedBox(width: 4),
                  ],
                  _CardButton(
                    icon: _editing
                        ? Icons.close_rounded
                        : entry.configured
                            ? Icons.refresh_rounded
                            : Icons.add_rounded,
                    color: _editing ? AppTheme.textMuted : brandColor,
                    tooltip: _editing
                        ? 'Cancel'
                        : entry.configured
                            ? 'Update key'
                            : 'Add key',
                    onTap: () => setState(() {
                      _editing = !_editing;
                      if (!_editing) _controller.clear();
                    }),
                  ),
                ],
              ),
            ),

            // ── Masked key display (when configured & not editing) ────────
            if (entry.configured && !_editing && entry.maskedKey != null) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline_rounded,
                        size: 13, color: AppTheme.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _showKey
                            ? (entry.maskedKey ?? '')
                            : '•' * 36,
                        style: const TextStyle(
                          fontFamily: 'GeistMono',
                          fontSize: 12,
                          color: AppTheme.textMuted,
                          letterSpacing: 1,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _showKey = !_showKey),
                      child: Icon(
                        _showKey
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        size: 15,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ── Edit / Add key input ──────────────────────────────────────
            if (_editing) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter API key',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: AppTheme.textMuted, letterSpacing: 0.8),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _controller,
                      obscureText: !_showKey,
                      autofocus: true,
                      style: const TextStyle(
                        fontFamily: 'GeistMono',
                        fontSize: 13,
                        color: AppTheme.textPrimary,
                        letterSpacing: 0.5,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Paste your ${entry.provider} key here...',
                        prefixIcon: const Icon(Icons.key_rounded, size: 16),
                        suffixIcon: GestureDetector(
                          onTap: () => setState(() => _showKey = !_showKey),
                          child: Icon(
                            _showKey
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: 16,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ),
                      onSubmitted: (_) => _handleSave(),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => setState(() {
                            _editing = false;
                            _controller.clear();
                          }),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _saving ? null : _handleSave,
                          icon: _saving
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: Colors.white),
                                )
                              : const Icon(Icons.save_rounded, size: 14),
                          label: Text(_saving ? 'Saving...' : 'Save Key'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brandColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            // ── Model selector ────────────────────────────────────────────
            if (entry.models.isNotEmpty) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DEFAULT MODEL',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            letterSpacing: 1.2,
                            color: AppTheme.textMuted,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: entry.models.map((model) {
                        final isSelected =
                            selectedModel?.id == model.id;
                        return _ModelChip(
                          model: model,
                          isSelected: isSelected,
                          brandColor: brandColor,
                          onTap: () => widget.onModelSelect(model.id),
                        );
                      }).toList(),
                    ),
                    if (selectedModel != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '→ ${selectedModel.role}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: brandColor.withOpacity(0.8),
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return '${diff.inMinutes}m ago';
  }
}

class _StatusChip extends StatelessWidget {
  final bool configured;
  const _StatusChip({required this.configured});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: configured
            ? AppTheme.accentSuccess.withOpacity(0.1)
            : AppTheme.accentWarning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: configured ? AppTheme.accentSuccess : AppTheme.accentWarning,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            configured ? 'Active' : 'Not set',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: configured ? AppTheme.accentSuccess : AppTheme.accentWarning,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelChip extends StatefulWidget {
  final ApiModelVariant model;
  final bool isSelected;
  final Color brandColor;
  final VoidCallback onTap;

  const _ModelChip({
    required this.model,
    required this.isSelected,
    required this.brandColor,
    required this.onTap,
  });

  @override
  State<_ModelChip> createState() => _ModelChipState();
}

class _ModelChipState extends State<_ModelChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? widget.brandColor.withOpacity(0.15)
                : _hovered
                    ? AppTheme.bgElevated
                    : AppTheme.bgSurface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: widget.isSelected
                  ? widget.brandColor.withOpacity(0.5)
                  : AppTheme.borderSubtle,
              width: widget.isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isSelected) ...[
                Icon(Icons.check_circle_rounded,
                    size: 11, color: widget.brandColor),
                const SizedBox(width: 4),
              ],
              Text(
                widget.model.displayName,
                style: TextStyle(
                  fontFamily: 'GeistMono',
                  fontSize: 11,
                  fontWeight: widget.isSelected
                      ? FontWeight.w700
                      : FontWeight.w400,
                  color: widget.isSelected
                      ? widget.brandColor
                      : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardButton extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _CardButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_CardButton> createState() => _CardButtonState();
}

class _CardButtonState extends State<_CardButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 130),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _hovered
                  ? widget.color.withOpacity(0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(widget.icon, size: 16, color: widget.color),
          ),
        ),
      ),
    );
  }
}



// ─── Rules Panel ─────────────────────────────────────────────────────────────

class _RulesPanel extends ConsumerWidget {
  const _RulesPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(rulesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SectionHeader(
                title: 'Automation Rules',
                subtitle:
                    'Deterministic trigger→action pairs — no model call required.',
                icon: Icons.rule_rounded,
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add_rounded, size: 14),
                label: const Text('New Rule'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentPrimary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  textStyle: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < rules.length; i++)
            _RuleCard(
              rule: rules[i],
              onToggle: () =>
                  ref.read(rulesProvider.notifier).toggleRule(rules[i].id),
              onDelete: () =>
                  ref.read(rulesProvider.notifier).deleteRule(rules[i].id),
            )
                .animate()
                .fadeIn(duration: 200.ms, delay: (i * 50).ms),
        ],
      ),
    );
  }
}

class _RuleCard extends StatefulWidget {
  final Rule rule;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _RuleCard({
    required this.rule,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  State<_RuleCard> createState() => _RuleCardState();
}

class _RuleCardState extends State<_RuleCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final rule = widget.rule;
    final triggerColor = _triggerColor(rule.trigger);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _hovered ? AppTheme.bgElevated : AppTheme.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered ? AppTheme.borderDefault : AppTheme.borderSubtle,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Enable toggle
              Switch(
                value: rule.enabled,
                onChanged: (_) => widget.onToggle(),
                activeColor: AppTheme.accentSuccess,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          rule.name,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: rule.enabled
                                        ? AppTheme.textPrimary
                                        : AppTheme.textMuted,
                                  ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: triggerColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            rule.trigger.name,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: triggerColor, fontSize: 10),
                          ),
                        ),
                        if (rule.matchCount > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${rule.matchCount} matches',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: AppTheme.accentSuccess),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rule.description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.code_rounded,
                            size: 11, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            rule.triggerPattern,
                            style: const TextStyle(
                              fontFamily: 'GeistMono',
                              fontSize: 11,
                              color: AppTheme.textMuted,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded,
                            size: 11, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          rule.action,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppTheme.accentPrimary,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedOpacity(
                opacity: _hovered ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 150),
                child: IconButton(
                  onPressed: widget.onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  iconSize: 16,
                  color: AppTheme.accentDanger,
                  tooltip: 'Delete rule',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(32, 32),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _triggerColor(RuleTrigger trigger) {
    switch (trigger) {
      case RuleTrigger.fileChange:
      case RuleTrigger.folderWatch:
        return AppTheme.accentInfo;
      case RuleTrigger.clipboardContent:
        return AppTheme.accentWarning;
      case RuleTrigger.scheduled:
        return AppTheme.accentSecondary;
      case RuleTrigger.manual:
        return AppTheme.accentPrimary;
    }
  }
}

// ─── Skills Panel ─────────────────────────────────────────────────────────────

class _SkillsPanel extends ConsumerWidget {
  const _SkillsPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skills = ref.watch(skillsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: 'Skill Registry',
            subtitle:
                'Versioned, permissioned capability plugins — hot-loadable.',
            icon: Icons.extension_rounded,
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < skills.length; i++)
            _SkillCard(
              skill: skills[i],
              onToggle: () =>
                  ref.read(skillsProvider.notifier).toggleSkill(skills[i].id),
            )
                .animate()
                .fadeIn(duration: 200.ms, delay: (i * 50).ms),
        ],
      ),
    );
  }
}

class _SkillCard extends StatefulWidget {
  final Skill skill;
  final VoidCallback onToggle;

  const _SkillCard({required this.skill, required this.onToggle});

  @override
  State<_SkillCard> createState() => _SkillCardState();
}

class _SkillCardState extends State<_SkillCard> {
  bool _hovered = false;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final skill = widget.skill;
    final domainColor = _domainColor(skill.domain);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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
          child: Column(
            children: [
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Switch(
                        value: skill.enabled,
                        onChanged: (_) => widget.onToggle(),
                        activeColor: AppTheme.accentSuccess,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: domainColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          skill.domain,
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: domainColor, fontSize: 10),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  skill.name,
                                  style: const TextStyle(
                                    fontFamily: 'GeistMono',
                                    fontSize: 13,
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'v${skill.version}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: AppTheme.textMuted),
                                ),
                              ],
                            ),
                            Text(
                              skill.description,
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${skill.usageCount} uses',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppTheme.accentSuccess,
                            ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        _expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: AppTheme.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (_expanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      _SkillDetailRow(
                        label: 'Permissions',
                        child: Wrap(
                          spacing: 6,
                          children: skill.permissions
                              .map((p) => _PermChip(label: p))
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _SkillDetailRow(
                        label: 'Tools',
                        child: Wrap(
                          spacing: 6,
                          children: skill.tools
                              .map((t) => _PermChip(
                                    label: t,
                                    color: AppTheme.accentSecondary,
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _domainColor(String domain) {
    switch (domain) {
      case 'coding':
        return AppTheme.accentPrimary;
      case 'browser':
        return AppTheme.accentInfo;
      case 'website':
        return AppTheme.accentSuccess;
      case 'windows':
        return AppTheme.accentWarning;
      default:
        return AppTheme.textSecondary;
    }
  }
}

class _SkillDetailRow extends StatelessWidget {
  final String label;
  final Widget child;

  const _SkillDetailRow({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppTheme.textMuted,
                ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _PermChip extends StatelessWidget {
  final String label;
  final Color color;

  const _PermChip({
    required this.label,
    this.color = AppTheme.accentDanger,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'GeistMono',
          fontSize: 10,
          color: color,
        ),
      ),
    );
  }
}

// ─── Preferences Panel ───────────────────────────────────────────────────────

class _PreferencesPanel extends StatefulWidget {
  const _PreferencesPanel();

  @override
  State<_PreferencesPanel> createState() => _PreferencesPanelState();
}

class _PreferencesPanelState extends State<_PreferencesPanel> {
  bool _localFirst = true;
  bool _confirmDestructive = true;
  bool _streamTokens = true;
  bool _auditLog = true;
  double _tokenBudget = 50000;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: 'Preferences',
            subtitle: 'Runtime behavior and cost/privacy controls.',
            icon: Icons.tune_rounded,
          ),
          const SizedBox(height: 24),
          _PreferenceGroup(
            title: 'Privacy & Security',
            children: [
              _PrefToggle(
                label: 'Local-first model routing',
                description:
                    'Prefer local models for privacy-sensitive context before cloud escalation.',
                value: _localFirst,
                onChanged: (v) => setState(() => _localFirst = v),
              ),
              _PrefToggle(
                label: 'Confirm destructive actions',
                description:
                    'Require explicit confirmation for file deletions, payments, and first-time skill access.',
                value: _confirmDestructive,
                onChanged: (v) => setState(() => _confirmDestructive = v),
              ),
              _PrefToggle(
                label: 'Audit logging',
                description:
                    'Record every AI decision, tool call, and verification verdict.',
                value: _auditLog,
                onChanged: (v) => setState(() => _auditLog = v),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _PreferenceGroup(
            title: 'Streaming & Display',
            children: [
              _PrefToggle(
                label: 'Stream model tokens',
                description:
                    'Show model output as it arrives instead of waiting for completion.',
                value: _streamTokens,
                onChanged: (v) => setState(() => _streamTokens = v),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _PreferenceGroup(
            title: 'Cost Controls',
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Token budget per task',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: AppTheme.textPrimary),
                        ),
                        Text(
                          '${_tokenBudget.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} tokens',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: AppTheme.accentPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tasks exceeding this budget surface a confirmation before continuing.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppTheme.accentPrimary,
                        inactiveTrackColor: AppTheme.borderSubtle,
                        thumbColor: AppTheme.accentPrimary,
                        overlayColor: AppTheme.accentPrimary.withOpacity(0.12),
                      ),
                      child: Slider(
                        value: _tokenBudget,
                        min: 10000,
                        max: 200000,
                        divisions: 19,
                        onChanged: (v) => setState(() => _tokenBudget = v),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          // Version info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: AppTheme.accentGradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.hub_rounded,
                      color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Anant — AI Operating Layer',
                        style: Theme.of(context).textTheme.titleSmall),
                    Text('Version 1.0.0 · MVP Build',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
                const Spacer(),
                Text(
                  'Understand → Plan → Act → Verify → Remember',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.textMuted,
                        fontStyle: FontStyle.italic,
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

class _PreferenceGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _PreferenceGroup({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                letterSpacing: 1.2,
                color: AppTheme.textMuted,
              ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: children[i],
                ),
                if (i < children.length - 1)
                  const Divider(height: 1, indent: 16, endIndent: 16),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PrefToggle extends StatelessWidget {
  final String label;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PrefToggle({
    required this.label,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppTheme.textPrimary,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.accentSuccess,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}

// ─── Section Header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppTheme.accentPrimary),
            const SizedBox(width: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
