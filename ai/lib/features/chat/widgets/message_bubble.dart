import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import 'package:intl/intl.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isLast;

  const MessageBubble({
    super.key,
    required this.message,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == MessageRole.user;
    final isStreaming = message.state == MessageState.streaming;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            _Avatar(isUser: false),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.6,
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isUser
                        ? AppTheme.accentPrimary.withOpacity(0.15)
                        : AppTheme.bgCard,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    border: Border.all(
                      color: isUser
                          ? AppTheme.accentPrimary.withOpacity(0.3)
                          : AppTheme.borderSubtle,
                    ),
                  ),
                  child: isStreaming
                      ? _StreamingIndicator()
                      : _MessageContent(content: message.content),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (message.taskId != null) ...[
                      const Icon(Icons.timeline_outlined,
                          size: 11, color: AppTheme.accentPrimary),
                      const SizedBox(width: 3),
                      Text(
                        'Task created',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.accentPrimary,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      DateFormat('HH:mm').format(message.timestamp),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 12),
            _Avatar(isUser: true),
          ],
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final bool isUser;

  const _Avatar({required this.isUser});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: isUser
            ? const LinearGradient(
                colors: [Color(0xFF5B8DEF), Color(0xFF3B6FDB)],
              )
            : AppTheme.accentGradient,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        isUser ? Icons.person_rounded : Icons.hub_rounded,
        color: Colors.white,
        size: 16,
      ),
    );
  }
}

class _MessageContent extends StatelessWidget {
  final String content;

  const _MessageContent({required this.content});

  @override
  Widget build(BuildContext context) {
    // Simple markdown-like rendering: bold, code blocks
    return _buildRichText(context, content);
  }

  Widget _buildRichText(BuildContext context, String text) {
    final lines = text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.asMap().entries.map((entry) {
        final i = entry.key;
        final line = entry.value;

        if (line.startsWith('**') && line.endsWith('**') && line.length > 4) {
          return Padding(
            padding: EdgeInsets.only(top: i > 0 ? 4 : 0),
            child: Text(
              line.replaceAll('**', ''),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          );
        }

        if (line.startsWith('• ') || line.startsWith('- ')) {
          return Padding(
            padding: const EdgeInsets.only(top: 2),
            child: _InlineText(
              text: line,
              context: context,
            ),
          );
        }

        if (line.startsWith('`') && line.endsWith('`')) {
          return Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.bgBase,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Text(
              line.replaceAll('`', ''),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: AppTheme.accentInfo,
              ),
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.only(top: i > 0 && line.isEmpty ? 4 : 0),
          child: _InlineText(text: line, context: context),
        );
      }).toList(),
    );
  }
}

class _InlineText extends StatelessWidget {
  final String text;
  final BuildContext context;

  const _InlineText({required this.text, required this.context});

  @override
  Widget build(BuildContext outerContext) {
    // Parse inline bold (**text**) and code (`text`)
    final spans = <TextSpan>[];
    final parts = text.split(RegExp(r'(\*\*[^*]+\*\*|`[^`]+`)'));
    final matches =
        RegExp(r'\*\*([^*]+)\*\*|`([^`]+)`').allMatches(text).toList();

    int lastEnd = 0;
    for (final match in matches) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: text.substring(lastEnd, match.start),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textPrimary,
            height: 1.5,
          ),
        ));
      }
      final isBold = match.group(1) != null;
      if (isBold) {
        spans.add(TextSpan(
          text: match.group(1),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ));
      } else {
        spans.add(TextSpan(
          text: match.group(2),
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            color: AppTheme.accentInfo,
            backgroundColor: Color(0xFF0D1117),
          ),
        ));
      }
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastEnd),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppTheme.textPrimary,
          height: 1.5,
        ),
      ));
    }

    if (spans.isEmpty) {
      return Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppTheme.textPrimary,
          height: 1.5,
        ),
      );
    }

    return RichText(text: TextSpan(children: spans));
  }
}

class _StreamingIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < 3; i++)
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: const BoxDecoration(
              color: AppTheme.accentPrimary,
              shape: BoxShape.circle,
            ),
          )
              .animate(onPlay: (c) => c.repeat())
              .scaleXY(
                begin: 0.5,
                end: 1.0,
                duration: 600.ms,
                delay: Duration(milliseconds: i * 150),
                curve: Curves.easeInOut,
              )
              .then()
              .scaleXY(
                begin: 1.0,
                end: 0.5,
                duration: 600.ms,
              ),
      ],
    );
  }
}
