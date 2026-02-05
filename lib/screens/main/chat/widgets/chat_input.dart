import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../config/theme/colors.dart';
import '../../../../providers/chat_provider.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../providers/document_provider.dart';

class ChatInput extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;

  const ChatInput({
    super.key,
    required this.controller,
    required this.onSend,
  });

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> with TickerProviderStateMixin {
  bool _hasText = false;

  // Animation controllers
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late AnimationController _slideController;
  late AnimationController _micScaleController;

  // Animations
  late Animation<double> _pulseAnimation;
  late Animation<double> _micScaleAnimation;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);

    // Pulse animation for recording indicator
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Wave animation for sound visualization
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    // Slide animation for cancel gesture
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    // Mic scale animation
    _micScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _micScaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _micScaleController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _slideController.dispose();
    _micScaleController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = widget.controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() {
        _hasText = hasText;
      });
    }
  }

  Future<void> _startRecording() async {
    final chatProvider = context.read<ChatProvider>();

    // Haptic feedback
    HapticFeedback.mediumImpact();

    // Start animations
    _pulseController.repeat(reverse: true);
    _waveController.repeat();
    _micScaleController.forward();

    final success = await chatProvider.startRecording();
    if (!success && mounted) {
      _stopAnimations();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(chatProvider.errorMessage ?? 'Could not start recording. Please check microphone permissions.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _stopRecordingAndSend() async {
    final chatProvider = context.read<ChatProvider>();
    final authProvider = context.read<AuthProvider>();
    final documentProvider = context.read<DocumentProvider>();

    // Haptic feedback
    HapticFeedback.lightImpact();

    _stopAnimations();

    final user = authProvider.user;
    if (user != null) {
      await chatProvider.stopRecordingAndSend(
        user: user,
        documents: documentProvider.documents,
      );
    }
  }

  Future<void> _cancelRecording() async {
    final chatProvider = context.read<ChatProvider>();

    // Haptic feedback
    HapticFeedback.heavyImpact();

    _stopAnimations();
    await chatProvider.cancelRecording();
  }

  void _stopAnimations() {
    _pulseController.stop();
    _pulseController.reset();
    _waveController.stop();
    _waveController.reset();
    _micScaleController.reverse();
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<ChatProvider>(
      builder: (context, chatProvider, child) {
        final isRecording = chatProvider.isRecording;
        final isSending = chatProvider.isSending;
        final isTranscribing = chatProvider.isTranscribing;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: isRecording || isTranscribing
                  ? _buildRecordingUI(isDark, chatProvider)
                  : _buildNormalUI(isDark, chatProvider, isSending),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecordingUI(bool isDark, ChatProvider chatProvider) {
    final isTranscribing = chatProvider.isTranscribing;

    return Container(
      key: const ValueKey('recording'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.red.withOpacity(0.05),
            Colors.red.withOpacity(0.1),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.red.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Cancel button
          _buildCancelButton(),

          const SizedBox(width: 12),

          // Recording info section
          Expanded(
            child: isTranscribing
                ? _buildProcessingIndicator()
                : _buildRecordingInfo(chatProvider, isDark),
          ),

          const SizedBox(width: 12),

          // Send button
          _buildSendRecordingButton(chatProvider),
        ],
      ),
    );
  }

  Widget _buildCancelButton() {
    return GestureDetector(
      onTap: _cancelRecording,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.15),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.grey,
          size: 22,
        ),
      ),
    );
  }

  Widget _buildRecordingInfo(ChatProvider chatProvider, bool isDark) {
    return Row(
      children: [
        // Animated recording indicator
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(_pulseAnimation.value),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.4 * _pulseAnimation.value),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
            );
          },
        ),

        const SizedBox(width: 10),

        // Duration
        Text(
          _formatDuration(chatProvider.recordingDuration),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.red,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),

        const SizedBox(width: 16),

        // Animated waveform
        Expanded(
          child: _buildAnimatedWaveform(isDark),
        ),
      ],
    );
  }

  Widget _buildAnimatedWaveform(bool isDark) {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        return SizedBox(
          height: 32,
          child: CustomPaint(
            painter: _LiveWaveformPainter(
              animationValue: _waveController.value,
              color: Colors.red,
              isDark: isDark,
            ),
            size: const Size(double.infinity, 32),
          ),
        );
      },
    );
  }

  Widget _buildProcessingIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(Colors.red.shade400),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'Processing...',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Colors.red.shade400,
          ),
        ),
      ],
    );
  }

  Widget _buildSendRecordingButton(ChatProvider chatProvider) {
    final isProcessing = chatProvider.isSending || chatProvider.isTranscribing;

    return GestureDetector(
      onTap: isProcessing ? null : _stopRecordingAndSend,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          gradient: isProcessing
              ? null
              : const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          color: isProcessing ? Colors.grey.shade300 : null,
          shape: BoxShape.circle,
          boxShadow: isProcessing
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: isProcessing
            ? const Padding(
                padding: EdgeInsets.all(14),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 22,
              ),
      ),
    );
  }

  Widget _buildNormalUI(bool isDark, ChatProvider chatProvider, bool isSending) {
    return Row(
      key: const ValueKey('normal'),
      children: [
        // Mic button
        ScaleTransition(
          scale: _micScaleAnimation,
          child: GestureDetector(
            onTap: isSending ? null : _startRecording,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: isSending
                    ? null
                    : LinearGradient(
                        colors: [
                          AppColors.primary.withOpacity(0.1),
                          AppColors.primary.withOpacity(0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                color: isSending ? Colors.grey.shade200 : null,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSending
                      ? Colors.grey.shade300
                      : AppColors.primary.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.mic_rounded,
                color: isSending ? Colors.grey : AppColors.primary,
                size: 24,
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Text input
        Expanded(
          child: Container(
            constraints: const BoxConstraints(maxHeight: 120),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark ? AppColors.borderDark : Colors.grey.shade200,
              ),
            ),
            child: TextField(
              controller: widget.controller,
              enabled: !isSending,
              maxLines: null,
              textInputAction: TextInputAction.newline,
              style: TextStyle(
                fontSize: 15,
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
              decoration: InputDecoration(
                hintText: 'Ask me anything...',
                hintStyle: TextStyle(
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : Colors.grey.shade400,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Send button
        GestureDetector(
          onTap: (_hasText && !isSending) ? widget.onSend : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: (_hasText && !isSending)
                  ? const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: (_hasText && !isSending) ? null : Colors.grey.shade200,
              shape: BoxShape.circle,
              boxShadow: (_hasText && !isSending)
                  ? [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: isSending
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : Icon(
                    Icons.send_rounded,
                    color: (_hasText && !isSending)
                        ? Colors.white
                        : Colors.grey.shade400,
                    size: 22,
                  ),
          ),
        ),
      ],
    );
  }
}

// Custom painter for live waveform animation
class _LiveWaveformPainter extends CustomPainter {
  final double animationValue;
  final Color color;
  final bool isDark;
  final Random _random = Random(42); // Fixed seed for consistent pattern

  _LiveWaveformPainter({
    required this.animationValue,
    required this.color,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;

    final barWidth = 3.0;
    final barSpacing = 4.0;
    final barCount = (size.width / (barWidth + barSpacing)).floor();
    final centerY = size.height / 2;

    for (int i = 0; i < barCount; i++) {
      final x = i * (barWidth + barSpacing) + barWidth / 2;

      // Create wave effect with animation
      final phase = (i / barCount) * 2 * pi;
      final wave = sin(phase + animationValue * 2 * pi);

      // Base height with some randomness
      final baseHeight = 0.3 + _random.nextDouble() * 0.4;
      final animatedHeight = baseHeight + (wave * 0.3);
      final height = size.height * animatedHeight.clamp(0.15, 0.9);

      // Gradient opacity based on position
      final opacity = 0.4 + (sin(phase + animationValue * 2 * pi) + 1) * 0.3;
      paint.color = color.withOpacity(opacity);

      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiveWaveformPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
