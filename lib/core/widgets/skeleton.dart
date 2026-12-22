import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../l10n/bilingual.dart';
import 'app_logo.dart';

/// Drives one shimmer sweep shared by every [SkeletonBox] below it, so the
/// highlight crosses the whole page instead of flickering per box.
///
/// The animation stops when the device asks for reduced motion.
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: tr(context, en: 'Loading', ms: 'Sedang memuatkan'),
    child: ExcludeSemantics(
      child: _ShimmerScope(
        animation: _controller,
        origin: context,
        child: widget.child,
      ),
    ),
  );
}

class _ShimmerScope extends InheritedWidget {
  const _ShimmerScope({
    required this.animation,
    required this.origin,
    required super.child,
  });

  final Animation<double> animation;
  final BuildContext origin;

  @override
  bool updateShouldNotify(_ShimmerScope oldWidget) =>
      animation != oldWidget.animation || origin != oldWidget.origin;
}

/// Placeholder shape. Must sit below a [SkeletonShimmer].
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 7});

  const SkeletonBox.circle(double size, {super.key})
    : width = size,
      height = size,
      radius = size / 2;

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_ShimmerScope>()!;
    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: Builder(
        builder: (boxContext) => CustomPaint(
          painter: _ShimmerPainter(
            animation: scope.animation,
            origin: scope.origin,
            box: boxContext,
            radius: radius,
          ),
        ),
      ),
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter({
    required this.animation,
    required this.origin,
    required this.box,
    required this.radius,
  }) : super(repaint: animation);

  static const _base = Color(0xFFE6E2F3);
  static const _highlight = Color(0xFFF7F6FD);

  final Animation<double> animation;
  final BuildContext origin;
  final BuildContext box;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final page = origin.findRenderObject()! as RenderBox;
    final offset = (box.findRenderObject()! as RenderBox).localToGlobal(
      Offset.zero,
      ancestor: page,
    );
    final width = page.size.width;
    // Sweep from fully off the left edge to fully off the right edge.
    final left = width * (animation.value * 2 - 1) - offset.dx;
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment(-1, -0.25),
        end: Alignment(1, 0.25),
        colors: [_base, _highlight, _base],
        stops: [0.25, 0.5, 0.75],
      ).createShader(Rect.fromLTWH(left, -offset.dy, width, width));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ShimmerPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.animation != animation;
}

/// Cross-fades a full-height skeleton into the loaded content.
class SkeletonSwitcher extends StatelessWidget {
  const SkeletonSwitcher({
    super.key,
    required this.loading,
    required this.skeleton,
    required this.builder,
  });

  final bool loading;
  final Widget skeleton;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 260),
    layoutBuilder: (current, previous) =>
        Stack(fit: StackFit.expand, children: [...previous, ?current]),
    child: KeyedSubtree(
      key: ValueKey(loading),
      child: loading ? skeleton : builder(context),
    ),
  );
}

/// Skeleton column that clips at the bottom of the screen instead of
/// overflowing.
class SkeletonPage extends StatelessWidget {
  const SkeletonPage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: child,
    ),
  );
}

/// Text lines as fractions of the available width.
class _Lines extends StatelessWidget {
  const _Lines(this.widths);

  final List<double> widths;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (index, width) in widths.indexed) ...[
        if (index > 0) const SizedBox(height: 9),
        FractionallySizedBox(
          widthFactor: width,
          child: SkeletonBox(height: index == 0 ? 16 : 12),
        ),
      ],
    ],
  );
}

class _JobCardSkeleton extends StatelessWidget {
  const _JobCardSkeleton();

  @override
  Widget build(BuildContext context) => const _SkeletonCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SkeletonBox(width: 46, height: 46, radius: 14),
            SizedBox(width: 12),
            Expanded(child: _Lines([0.8, 0.5])),
          ],
        ),
        SizedBox(height: 16),
        _Lines([0.65, 0.75]),
        SizedBox(height: 16),
        Row(
          children: [
            SkeletonBox(width: 96, height: 24, radius: 12),
            SizedBox(width: 8),
            SkeletonBox(width: 110, height: 24, radius: 12),
          ],
        ),
        SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SkeletonBox(width: 104, height: 20),
            SkeletonBox(width: 76, height: 12),
          ],
        ),
      ],
    ),
  );
}

/// Job cards only, for use inside another scroll view.
class JobCardsSkeleton extends StatelessWidget {
  const JobCardsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonShimmer(
    child: Column(
      children: [_JobCardSkeleton(), _JobCardSkeleton(), _JobCardSkeleton()],
    ),
  );
}

/// Simple cards: applications, job posts, candidates and review requests.
class CardListSkeleton extends StatelessWidget {
  const CardListSkeleton({super.key, this.leading = false});

  final bool leading;

  @override
  Widget build(BuildContext context) => SkeletonPage(
    children: [
      for (var i = 0; i < 6; i++)
        _SkeletonCard(
          child: Row(
            children: [
              if (leading) ...[
                const SkeletonBox.circle(44),
                const SizedBox(width: 12),
              ],
              const Expanded(child: _Lines([0.75, 0.95, 0.55])),
              const SizedBox(width: 12),
              const SkeletonBox(width: 72, height: 24, radius: 12),
            ],
          ),
        ),
    ],
  );
}

class TimetableSkeleton extends StatelessWidget {
  const TimetableSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPage(
    children: [
      const _SkeletonCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Lines([0.7, 1, 0.85]),
            SizedBox(height: 18),
            SkeletonBox(width: 180, height: 48, radius: 12),
          ],
        ),
      ),
      for (var day = 0; day < 3; day++) ...const [
        SizedBox(height: 8),
        SkeletonBox(width: 90, height: 16),
        SizedBox(height: 10),
        _SkeletonCard(
          child: Row(
            children: [
              SkeletonBox(width: 48, height: 40, radius: 10),
              SizedBox(width: 14),
              Expanded(child: _Lines([0.7, 0.5])),
            ],
          ),
        ),
      ],
    ],
  );
}

class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPage(
    children: [
      const _SkeletonCard(
        child: Column(
          children: [
            Row(
              children: [
                SkeletonBox.circle(56),
                SizedBox(width: 14),
                Expanded(child: _Lines([0.6, 0.85])),
              ],
            ),
            SizedBox(height: 20),
            SkeletonBox(height: 54, radius: 12),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const SkeletonBox(width: 140, height: 18),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (final width in <double>[150, 120, 170, 110, 140, 160, 130, 180])
            SkeletonBox(width: width, height: 36, radius: 18),
        ],
      ),
    ],
  );
}

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  static const _metric = Expanded(
    child: _SkeletonCard(child: _Lines([0.5, 0.8])),
  );

  @override
  Widget build(BuildContext context) => const SkeletonPage(
    children: [
      _Lines([0.65, 0.85]),
      SizedBox(height: 16),
      SkeletonBox(height: 210, radius: AppSpacing.cardRadius),
      SizedBox(height: 16),
      Row(children: [_metric, SizedBox(width: 12), _metric]),
      Row(children: [_metric, SizedBox(width: 12), _metric]),
      SizedBox(height: 8),
      SkeletonBox(width: 180, height: 18),
      SizedBox(height: 14),
      _SkeletonCard(child: _Lines([0.7, 0.9])),
      _SkeletonCard(child: _Lines([0.6, 0.8])),
    ],
  );
}

class JobDetailSkeleton extends StatelessWidget {
  const JobDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonPage(
    children: [
      _JobCardSkeleton(),
      SizedBox(height: 12),
      SkeletonBox(width: 130, height: 18),
      SizedBox(height: 14),
      _Lines([1, 0.95, 0.9, 0.6]),
      SizedBox(height: 24),
      SkeletonBox(height: 200, radius: AppSpacing.cardRadius),
    ],
  );
}

/// Whole-screen placeholder while the account and role are being resolved.
class AppShellSkeleton extends StatelessWidget {
  const AppShellSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      title: const Row(
        children: [
          AppLogo(size: 34),
          SizedBox(width: 10),
          Flexible(child: Text('SiswaWorks', overflow: TextOverflow.ellipsis)),
        ],
      ),
    ),
    body: const SkeletonPage(
      children: [
        _Lines([0.5, 0.75]),
        SizedBox(height: 18),
        SkeletonBox(height: 48, radius: 24),
        SizedBox(height: 18),
        _JobCardSkeleton(),
        _JobCardSkeleton(),
        _JobCardSkeleton(),
      ],
    ),
  );
}
