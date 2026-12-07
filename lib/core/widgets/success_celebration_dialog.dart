import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_theme.dart';
import '../l10n/bilingual.dart';

/// Media Element 1: Interactive vector & particle celebration animation modal
/// displayed after job application submission, job publication, or Demo Premium activation.
class SuccessCelebrationDialog extends StatefulWidget {
  const SuccessCelebrationDialog({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  static Future<void> show(
    BuildContext context,
    String title,
    String subtitle,
  ) async {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => SuccessCelebrationDialog(
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<SuccessCelebrationDialog> createState() =>
      _SuccessCelebrationDialogState();
}

class _SuccessCelebrationDialogState extends State<SuccessCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  );

  late final Animation<double> _badgeScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.55, curve: Curves.elasticOut),
  );

  late final Animation<double> _checkProgress = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.25, 0.70, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _confettiProgress = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.10, 1.0, curve: Curves.easeOutQuad),
  );

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _replay() {
    HapticFeedback.selectionClick();
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.large),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 170,
                height: 170,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => CustomPaint(
                    painter: _CelebrationPainter(
                      badgeScale: _badgeScale.value,
                      checkProgress: _checkProgress.value,
                      confettiProgress: _confettiProgress.value,
                      primaryColor: scheme.primary,
                      accentColor: Colors.amber.shade600,
                      secondaryColor: scheme.tertiary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                widget.subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.large),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.small,
                runSpacing: AppSpacing.small,
                children: [
                  OutlinedButton.icon(
                    onPressed: _replay,
                    icon: const Icon(Icons.replay_outlined, size: 18),
                    label: Text(
                      tr(context, en: 'Replay', ms: 'Main Semula'),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      tr(context, en: 'Continue', ms: 'Teruskan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  const _CelebrationPainter({
    required this.badgeScale,
    required this.checkProgress,
    required this.confettiProgress,
    required this.primaryColor,
    required this.accentColor,
    required this.secondaryColor,
  });

  final double badgeScale;
  final double checkProgress;
  final double confettiProgress;
  final Color primaryColor;
  final Color accentColor;
  final Color secondaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // 1. Expanding pulse ring
    if (confettiProgress > 0 && confettiProgress < 1) {
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0 * (1.0 - confettiProgress)
        ..color = primaryColor.withValues(alpha: 1.0 - confettiProgress);
      canvas.drawCircle(
        center,
        32 + 46 * confettiProgress,
        ringPaint,
      );
    }

    // 2. Radial confetti particles
    final palette = [
      primaryColor,
      accentColor,
      secondaryColor,
      Colors.teal.shade400,
    ];
    const particleCount = 20;
    for (var i = 0; i < particleCount; i++) {
      final angle = (2 * math.pi * i) / particleCount + (i.isEven ? 0.12 : -0.1);
      final maxRadius = i.isEven ? 74.0 : 58.0;
      final dist = 24.0 + maxRadius * confettiProgress;
      final fade = (1.0 - confettiProgress * 0.85).clamp(0.0, 1.0);
      if (fade <= 0) continue;

      final pos = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist,
      );
      final paint = Paint()
        ..color = palette[i % palette.length].withValues(alpha: fade);
      if (i % 3 == 0) {
        canvas.drawCircle(pos, 4.2 * fade + 1.2, paint);
      } else {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(angle + confettiProgress * 2.5);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-4, -2.2, 8, 4.4),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.restore();
      }
    }

    // 3. Central badge circle
    final clampedScale = badgeScale.clamp(0.0, 1.35);
    if (clampedScale > 0) {
      final radius = 38.0 * clampedScale;
      final glowPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.16);
      canvas.drawCircle(center, radius + 9, glowPaint);

      final circlePaint = Paint()..color = primaryColor;
      canvas.drawCircle(center, radius, circlePaint);
    }

    // 4. Progressive stroke-animated checkmark
    if (checkProgress > 0) {
      final p1 = Offset(center.dx - 16, center.dy + 1);
      final p2 = Offset(center.dx - 4, center.dy + 13);
      final p3 = Offset(center.dx + 18, center.dy - 11);

      final checkPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path()..moveTo(p1.dx, p1.dy);
      if (checkProgress <= 0.45) {
        final t = checkProgress / 0.45;
        path.lineTo(
          p1.dx + (p2.dx - p1.dx) * t,
          p1.dy + (p2.dy - p1.dy) * t,
        );
      } else {
        path.lineTo(p2.dx, p2.dy);
        final t = (checkProgress - 0.45) / 0.55;
        path.lineTo(
          p2.dx + (p3.dx - p2.dx) * t,
          p2.dy + (p3.dy - p2.dy) * t,
        );
      }
      canvas.drawPath(path, checkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) =>
      oldDelegate.badgeScale != badgeScale ||
      oldDelegate.checkProgress != checkProgress ||
      oldDelegate.confettiProgress != confettiProgress;
}
