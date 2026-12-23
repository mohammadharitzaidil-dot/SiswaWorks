import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../settings/presentation/locale_controller.dart';
import 'auth_controller.dart';
import 'login_screen.dart';

/// Signed-out entry point: a welcome page first, then the sign-in or
/// registration form. Returning from the form shows the welcome page again.
class WelcomeFlow extends StatefulWidget {
  const WelcomeFlow({
    super.key,
    required this.authController,
    required this.localeController,
  });

  final AuthController authController;
  final LocaleController localeController;

  @override
  State<WelcomeFlow> createState() => _WelcomeFlowState();
}

class _WelcomeFlowState extends State<WelcomeFlow> {
  bool _showLogin = false;

  void _setLogin(bool value) => setState(() => _showLogin = value);

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280),
    child: _showLogin
        ? LoginScreen(
            key: const ValueKey('login'),
            authController: widget.authController,
            localeController: widget.localeController,
            onBack: () => _setLogin(false),
          )
        : LandingScreen(
            key: const ValueKey('landing'),
            localeController: widget.localeController,
            onGetStarted: () => _setLogin(true),
          ),
  );
}

class LandingScreen extends StatelessWidget {
  const LandingScreen({
    super.key,
    required this.localeController,
    required this.onGetStarted,
  });

  final LocaleController localeController;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    final isMalay = Localizations.localeOf(context).languageCode == 'ms';
    String label(String ms, String en) => isMalay ? ms : en;
    final textTheme = Theme.of(context).textTheme;

    final features = [
      (
        Icons.calendar_month_outlined,
        label('Ikut jadual kuliah', 'Fits your timetable'),
        label(
          'Kerja dipadankan dengan masa lapang anda.',
          'Jobs matched to your free hours between classes.',
        ),
      ),
      (
        Icons.school_outlined,
        label('Khas untuk pelajar', 'Made for students'),
        label(
          'Kerja sambilan di dalam dan sekitar kampus.',
          'Part-time work on and around campus.',
        ),
      ),
      (
        Icons.verified_outlined,
        label('Penganjur disahkan', 'Trusted organisers'),
        label(
          'Mohon, jejak status dan terima bayaran dengan yakin.',
          'Apply, track your status and get paid with confidence.',
        ),
      ),
    ];

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
        child: Stack(
          children: [
            Positioned(right: -70, top: -60, child: _bubble(220, 0.10)),
            Positioned(left: -90, bottom: 120, child: _bubble(200, 0.06)),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              onPressed: localeController.isBusy
                                  ? null
                                  : () => localeController.setLanguage(
                                      isMalay ? 'en' : 'ms',
                                    ),
                              icon: const Icon(Icons.translate, size: 18),
                              label: Text(
                                isMalay ? 'English' : 'Bahasa Melayu',
                              ),
                            ),
                          ),
                          const Spacer(),
                          EntranceAnimation(
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.20,
                                      ),
                                      blurRadius: 24,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: const AppLogo(size: 104),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          EntranceAnimation(
                            index: 1,
                            child: Text(
                              'SiswaWorks',
                              textAlign: TextAlign.center,
                              style: textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          EntranceAnimation(
                            index: 2,
                            child: Text(
                              label(
                                'Kerja sambilan kampus yang ikut jadual kuliah anda.',
                                'Campus part-time jobs that fit your class timetable.',
                              ),
                              textAlign: TextAlign.center,
                              style: textTheme.bodyLarge?.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          for (final (i, f) in features.indexed)
                            EntranceAnimation(
                              index: 3 + i,
                              child: _FeatureRow(
                                icon: f.$1,
                                title: f.$2,
                                body: f.$3,
                              ),
                            ),
                          const Spacer(),
                          const SizedBox(height: 24),
                          EntranceAnimation(
                            index: 6,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppTheme.brandDark,
                                minimumSize: const Size.fromHeight(54),
                                textStyle: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onPressed: onGetStarted,
                              child: Text(
                                label('Mula sekarang', 'Get started'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _bubble(double size, double alpha) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    ),
  );
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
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
