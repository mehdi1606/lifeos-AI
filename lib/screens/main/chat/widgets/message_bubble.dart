import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../../../../config/theme/colors.dart';
import '../../../../models/message_model.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../providers/chat_provider.dart';
import '../../../../services/audio/audio_service.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final Function(String)? onExplain;

  const MessageBubble({
    super.key,
    required this.message,
    this.onExplain,
  });

  void _showMessageOptions(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              if (!message.isUser && !message.isAudio) ...[
                ListTile(
                  leading: Icon(Icons.lightbulb_outline, color: AppColors.primary),
                  title: const Text('Explain this in detail'),
                  subtitle: const Text('Get a more detailed explanation'),
                  onTap: () {
                    Navigator.pop(context);
                    if (onExplain != null) {
                      onExplain!('Please explain this in more detail: "${message.content.substring(0, message.content.length > 100 ? 100 : message.content.length)}..."');
                    }
                  },
                ),
                ListTile(
                  leading: Icon(Icons.summarize, color: AppColors.primary),
                  title: const Text('Summarize this'),
                  subtitle: const Text('Get a shorter summary'),
                  onTap: () {
                    Navigator.pop(context);
                    if (onExplain != null) {
                      onExplain!('Please summarize this briefly: "${message.content.substring(0, message.content.length > 100 ? 100 : message.content.length)}..."');
                    }
                  },
                ),
                ListTile(
                  leading: Icon(Icons.quiz_outlined, color: AppColors.primary),
                  title: const Text('Give me examples'),
                  subtitle: const Text('Get practical examples'),
                  onTap: () {
                    Navigator.pop(context);
                    if (onExplain != null) {
                      onExplain!('Can you give me practical examples related to this: "${message.content.substring(0, message.content.length > 100 ? 100 : message.content.length)}..."');
                    }
                  },
                ),
              ],
              ListTile(
                leading: const Icon(Icons.copy, color: Colors.grey),
                title: const Text('Copy text'),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: message.content));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied to clipboard')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onLongPress: () => _showMessageOptions(context),
        child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            // AI Avatar
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
          ],

          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isUser
                        ? AppColors.primary
                        : (isDark ? AppColors.cardDark : AppColors.cardLight),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: message.isAudio
                      ? _AudioMessageContent(
                          message: message,
                          isUser: isUser,
                          isDark: isDark,
                        )
                      : isUser
                          ? Text(
                              message.content,
                              style: const TextStyle(
                                fontSize: 15,
                                color: Colors.white,
                                height: 1.4,
                              ),
                            )
                          : MarkdownBody(
                              data: message.content,
                              styleSheet: MarkdownStyleSheet(
                                p: TextStyle(
                                  fontSize: 15,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                  height: 1.4,
                                ),
                                h1: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                ),
                                h2: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                ),
                                h3: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                ),
                                code: TextStyle(
                                  fontSize: 13,
                                  backgroundColor: isDark
                                      ? AppColors.surfaceDark
                                      : AppColors.surfaceLight,
                                  fontFamily: 'monospace',
                                ),
                                codeblockDecoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.surfaceDark
                                      : AppColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                listBullet: TextStyle(
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                ),
                                strong: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                                em: const TextStyle(
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              selectable: true,
                            ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormatter.formatTime(message.timestamp),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight,
                  ),
                ),
              ],
            ),
          ),

          if (isUser) const SizedBox(width: 40),
        ],
      ),
      ),
    );
  }
}

class _AudioMessageContent extends StatefulWidget {
  final MessageModel message;
  final bool isUser;
  final bool isDark;

  const _AudioMessageContent({
    required this.message,
    required this.isUser,
    required this.isDark,
  });

  @override
  State<_AudioMessageContent> createState() => _AudioMessageContentState();
}

class _AudioMessageContentState extends State<_AudioMessageContent> {
  bool _isPlaying = false;
  double _progress = 0.0;

  @override
  Widget build(BuildContext context) {
    final audioService = context.read<ChatProvider>().audioService;
    final duration = widget.message.audioDuration ?? 0;

    return StreamBuilder<bool>(
      stream: audioService.playingStateStream,
      builder: (context, snapshot) {
        final isCurrentPlaying = audioService.isPlaying &&
            audioService.currentPlayingUrl == widget.message.audioUrl;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Play/Pause button
            GestureDetector(
              onTap: () => _togglePlayback(audioService),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: widget.isUser
                      ? Colors.white.withOpacity(0.2)
                      : AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCurrentPlaying ? Icons.pause : Icons.play_arrow,
                  color: widget.isUser ? Colors.white : AppColors.primary,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Waveform placeholder and duration
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Waveform visualization
                  StreamBuilder<Duration>(
                    stream: audioService.playbackPositionStream,
                    builder: (context, positionSnapshot) {
                      double progress = 0.0;
                      if (isCurrentPlaying && duration > 0) {
                        final position = positionSnapshot.data?.inSeconds ?? 0;
                        progress = position / duration;
                      }

                      return Container(
                        height: 32,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: CustomPaint(
                          painter: _WaveformPainter(
                            progress: progress,
                            isUser: widget.isUser,
                            isDark: widget.isDark,
                          ),
                          size: const Size(double.infinity, 32),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDuration(duration),
                    style: TextStyle(
                      fontSize: 12,
                      color: widget.isUser
                          ? Colors.white.withOpacity(0.7)
                          : (widget.isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight),
                    ),
                  ),
                ],
              ),
            ),

            // Mic icon
            const SizedBox(width: 8),
            Icon(
              Icons.mic,
              size: 16,
              color: widget.isUser
                  ? Colors.white.withOpacity(0.5)
                  : Colors.grey.withOpacity(0.5),
            ),
          ],
        );
      },
    );
  }

  Future<void> _togglePlayback(AudioService audioService) async {
    final url = widget.message.audioUrl;
    if (url == null) return;

    if (audioService.isPlaying && audioService.currentPlayingUrl == url) {
      await audioService.pauseAudio();
    } else if (audioService.currentPlayingUrl == url) {
      await audioService.resumeAudio();
    } else {
      await audioService.playAudio(url);
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}

class _WaveformPainter extends CustomPainter {
  final double progress;
  final bool isUser;
  final bool isDark;

  _WaveformPainter({
    required this.progress,
    required this.isUser,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = 3.0;
    final barSpacing = 2.0;
    final barCount = (size.width / (barWidth + barSpacing)).floor();
    final progressBars = (barCount * progress).floor();

    // Generate pseudo-random heights for waveform visualization
    final heights = List.generate(barCount, (index) {
      // Simple deterministic "random" heights
      final seed = (index * 7 + 3) % 10;
      return 0.3 + (seed / 10) * 0.7;
    });

    for (int i = 0; i < barCount; i++) {
      final x = i * (barWidth + barSpacing);
      final height = size.height * heights[i];
      final y = (size.height - height) / 2;

      final paint = Paint()
        ..style = PaintingStyle.fill;

      if (i < progressBars) {
        // Played portion
        paint.color = isUser
            ? Colors.white
            : AppColors.primary;
      } else {
        // Unplayed portion
        paint.color = isUser
            ? Colors.white.withOpacity(0.3)
            : (isDark
                ? AppColors.textTertiaryDark
                : AppColors.textTertiaryLight);
      }

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, height),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
