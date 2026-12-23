import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../l10n/bilingual.dart';

enum Tone { success, warning, danger, info, premium, neutral }

({Color bg, Color fg}) toneColors(BuildContext context, Tone tone) {
  final scheme = Theme.of(context).colorScheme;
  return switch (tone) {
    Tone.success => (bg: const Color(0xFFDFF5E6), fg: const Color(0xFF14532D)),
    Tone.warning => (bg: const Color(0xFFFFEFD2), fg: const Color(0xFF7A4100)),
    Tone.premium => (bg: const Color(0xFFFFEDB8), fg: const Color(0xFF5F4200)),
    Tone.danger => (bg: scheme.errorContainer, fg: scheme.onErrorContainer),
    Tone.info => (bg: scheme.primaryContainer, fg: scheme.onPrimaryContainer),
    Tone.neutral => (
      bg: scheme.surfaceContainerHigh,
      fg: scheme.onSurfaceVariant,
    ),
  };
}

/// Compact, tinted status label used for every badge in the app.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = toneColors(context, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: colors.fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: colors.fg, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Status of a student application, shared by students and organisers.
class ApplicationStatusPill extends StatelessWidget {
  const ApplicationStatusPill({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) => switch (status) {
    'accepted' => StatusPill(
      label: tr(context, en: 'Accepted', ms: 'Diterima'),
      tone: Tone.success,
      icon: Icons.check_circle_outline,
    ),
    'rejected' => StatusPill(
      label: tr(context, en: 'Rejected', ms: 'Ditolak'),
      tone: Tone.danger,
      icon: Icons.cancel_outlined,
    ),
    _ => StatusPill(
      label: tr(context, en: 'Pending', ms: 'Menunggu'),
      tone: Tone.warning,
      icon: Icons.hourglass_top_rounded,
    ),
  };
}

/// Lifecycle status of a job post.
class JobStatusPill extends StatelessWidget {
  const JobStatusPill({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) => switch (status) {
    'open' => StatusPill(
      label: tr(context, en: 'Open', ms: 'Dibuka'),
      tone: Tone.success,
      icon: Icons.lock_open_outlined,
    ),
    'closed' => StatusPill(
      label: tr(context, en: 'Closed', ms: 'Ditutup'),
      tone: Tone.neutral,
      icon: Icons.lock_outline,
    ),
    _ => StatusPill(
      label: tr(context, en: 'Draft', ms: 'Draf'),
      tone: Tone.warning,
      icon: Icons.edit_outlined,
    ),
  };
}

/// Rounded tinted square holding an icon.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.tone = Tone.info, this.size = 46});

  final IconData icon;
  final Tone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = toneColors(context, tone);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.5, color: colors.fg),
    );
  }
}

/// Icon followed by supporting text.
class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// Tinted inline banner for notices that stay on the page.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.message,
    this.tone = Tone.info,
    this.icon = Icons.info_outline,
  });

  final String message;
  final Tone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = toneColors(context, tone);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.bg,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: colors.fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: TextStyle(color: colors.fg)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Centered empty, informational or failed state with optional actions.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.tone = Tone.info,
    this.actions = const [],
  });

  /// Failed load with a retry button.
  StateMessage.error({
    super.key,
    required BuildContext context,
    required this.title,
    required VoidCallback onRetry,
  }) : icon = Icons.cloud_off_outlined,
       tone = Tone.danger,
       message = tr(
         context,
         en: 'Check your connection and try again.',
         ms: 'Semak sambungan anda dan cuba lagi.',
       ),
       actions = [
         FilledButton.icon(
           onPressed: onRetry,
           icon: const Icon(Icons.refresh),
           label: Text(tr(context, en: 'Try again', ms: 'Cuba lagi')),
         ),
       ];

  final IconData icon;
  final String title;
  final String? message;
  final Tone tone;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.large),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTile(icon, tone: tone, size: 72),
            const SizedBox(height: AppSpacing.medium),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.large),
              Wrap(
                spacing: AppSpacing.small,
                runSpacing: AppSpacing.small,
                alignment: WrapAlignment.center,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Keeps visited tabs alive (scroll position, filters, unsaved edits and
/// live data) while building each one only when it is first opened.
class LazyTabStack extends StatefulWidget {
  const LazyTabStack({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<LazyTabStack> createState() => _LazyTabStackState();
}

class _LazyTabStackState extends State<LazyTabStack>
    with SingleTickerProviderStateMixin {
  late final Set<int> _visited = {widget.index};
  late final AnimationController _switch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _switch,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(LazyTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visited.add(widget.index);
    if (oldWidget.index != widget.index) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _switch.value = 1;
      } else {
        _switch.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _switch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: widget.index,
    sizing: StackFit.expand,
    children: [
      for (var i = 0; i < widget.children.length; i++)
        if (!_visited.contains(i))
          const SizedBox.shrink()
        else
          // Same widget structure for every tab, so switching never
          // rebuilds a tab's state; only the active one animates.
          TickerMode(
            enabled: i == widget.index,
            child: FadeTransition(
              opacity: i == widget.index ? _curve : kAlwaysCompleteAnimation,
              child: SlideTransition(
                position:
                    (i == widget.index ? _curve : kAlwaysCompleteAnimation)
                        .drive(
                          Tween(begin: const Offset(0, 0.02), end: Offset.zero),
                        ),
                child: widget.children[i],
              ),
            ),
          ),
    ],
  );
}

/// Fades and lifts its child into place once, staggered by [index] so a
/// list appears card by card. Shows the child at once under reduced motion.
class EntranceAnimation extends StatefulWidget {
  const EntranceAnimation({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 18,
  });

  final Widget child;
  final int index;
  final double offset;

  @override
  State<EntranceAnimation> createState() => _EntranceAnimationState();
}

class _EntranceAnimationState extends State<EntranceAnimation>
    with SingleTickerProviderStateMixin {
  static const _stepMs = 60;
  static const _runMs = 420;

  late final int _delayMs = widget.index.clamp(0, 6) * _stepMs;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _delayMs + _runMs),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _delayMs / (_delayMs + _runMs),
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    child: widget.child,
    builder: (context, child) => Opacity(
      opacity: _progress.value,
      child: Transform.translate(
        offset: Offset(0, widget.offset * (1 - _progress.value)),
        child: child,
      ),
    ),
  );
}

/// Shrinks its child slightly while a finger is down, for tactile cards.
/// Works alongside the child's own InkWell.
class TapScale extends StatefulWidget {
  const TapScale({super.key, required this.child});

  final Widget child;

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down && !MediaQuery.disableAnimationsOf(context) ? 0.97 : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// Blue gradient banner with soft decorative circles, used for page heroes.
class GradientBanner extends StatelessWidget {
  const GradientBanner({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: AppTheme.brandGradient,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppTheme.brand.withValues(alpha: 0.18),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned(right: -40, top: -50, child: _bubble(150, 0.10)),
          Positioned(right: 50, bottom: -60, child: _bubble(110, 0.07)),
          Padding(padding: padding, child: child),
        ],
      ),
    ),
  );

  static Widget _bubble(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}

IconData categoryIcon(String? categoryId) => switch (categoryId) {
  'campus_event' => Icons.celebration_outlined,
  'academic_support' => Icons.menu_book_outlined,
  'admin_office' => Icons.badge_outlined,
  'fnb_hospitality' => Icons.restaurant_outlined,
  'media_creative' => Icons.photo_camera_outlined,
  'logistics_setup' => Icons.inventory_2_outlined,
  'it_technical' => Icons.computer_outlined,
  'community_outreach' => Icons.volunteer_activism_outlined,
  _ => Icons.work_outline,
};

/// Wraps a list item builder so items enter one after another, optionally
/// with [TapScale] for cards that open something when tapped.
IndexedWidgetBuilder staggeredItems(
  IndexedWidgetBuilder builder, {
  bool tapScale = false,
}) => (context, index) {
  final child = builder(context, index);
  return EntranceAnimation(
    index: index,
    child: tapScale ? TapScale(child: child) : child,
  );
};
