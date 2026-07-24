import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../widgets/message_bubble.dart';
import '../widgets/chat_input.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatMessagesProvider);

    ref.listen(chatMessagesProvider, (_, __) => _scrollToBottom());

    return Column(
      children: [
        // Top bar
        _ChatTopBar(),
        const Divider(height: 1),
        // Messages
        Expanded(
          child: messages.isEmpty
              ? const _EmptyState()
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 0),
                  itemCount: messages.length,
                  itemBuilder: (ctx, i) {
                    final msg = messages[i];
                    final isLast = i == messages.length - 1;
                    return MessageBubble(
                      key: ValueKey(msg.id),
                      message: msg,
                      isLast: isLast,
                    ).animate().fadeIn(
                      duration: 250.ms,
                      delay: isLast ? 0.ms : Duration.zero,
                    );
                  },
                ),
        ),
        // Input area
        const Divider(height: 1),
        ChatInput(
          onSend: (text) {
            ref.read(chatMessagesProvider.notifier).sendMessage(text);
          },
        ),
      ],
    );
  }
}

class _ChatTopBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(selectedProjectProvider);
    final apiKeys = ref.watch(apiKeysProvider);

    // Show the primary configured provider's selected model
    final configuredKey = apiKeys.where((k) => k.configured).isNotEmpty
        ? apiKeys.firstWhere((k) => k.configured)
        : null;
    final modelLabel = configuredKey?.selectedModel?.displayName ?? 'No model';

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
              Text(
                'Chat',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (project != null)
                Text(
                  project.name,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppTheme.accentPrimary),
                ),
            ],
          ),
          const Spacer(),
          // Model indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.bgElevated,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              children: [
                const Icon(Icons.bolt_rounded,
                    size: 14, color: AppTheme.accentWarning),
                const SizedBox(width: 4),
                Text(
                  modelLabel,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class _EmptyState extends StatelessWidget {
  const _EmptyState();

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
              gradient: AppTheme.accentGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.hub_rounded,
                color: Colors.white, size: 32),
          ),
          const SizedBox(height: 16),
          Text('What would you like to accomplish?',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Type a task to get started',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
