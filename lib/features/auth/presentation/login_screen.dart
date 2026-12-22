import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/emulator_badge.dart';
import '../../../core/widgets/google_logo.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/presentation/locale_controller.dart';
import '../domain/login_validation.dart';
import 'auth_controller.dart';
import 'auth_error_message.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authController,
    required this.localeController,
    this.onBack,
  });

  final AuthController authController;
  final LocaleController localeController;

  /// Returns to the landing page from the sign-in form, when there is one.
  final VoidCallback? onBack;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

enum _AuthMode { signIn, signUp, reset }

class _LoginScreenState extends State<LoginScreen> {
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  _AuthMode _mode = _AuthMode.signIn;
  final _confirmation = TextEditingController();
  String _accountType = 'individual';
  String label(String ms, String en) =>
      Localizations.localeOf(context).languageCode == 'ms' ? ms : en;
  String get registrationLabel => _accountType == 'individual'
      ? label('Daftar individu', 'Register as an individual')
      : label('Daftar organisasi', 'Register an organization');
  bool _resetSent = false;
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _submitted = false;

  Locale? _validationLocale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_validationLocale != locale && _submitted) {
      // FormField caches its error text. Revalidate after translated validators
      // have rebuilt, without clearing the user's input.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _formKey.currentState?.validate();
      });
    }
    _validationLocale = locale;
  }

  void _changeMode(_AuthMode mode) {
    if (widget.authController.isBusy) return;
    widget.authController.clearFailure();
    setState(() {
      _mode = mode;
      _formKey = GlobalKey<FormState>();
      _submitted = false;
      _resetSent = false;
      _password.clear();
      _confirmation.clear();
      _obscurePassword = true;
    });
  }

  Future<void> _submit() async {
    if (widget.authController.isBusy) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    switch (_mode) {
      case _AuthMode.signIn:
        await widget.authController.signIn(
          email: _email.text,
          password: _password.text,
        );
      case _AuthMode.signUp:
        final email = _email.text.trim();
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(registrationLabel),
            content: Text(email),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(label('Kembali', 'Back')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(
                  label('Sahkan pendaftaran', 'Confirm registration'),
                ),
              ),
            ],
          ),
        );
        if (!mounted || confirmed != true) return;
        await widget.authController.signUp(
          accountType: _accountType,
          email: _email.text,
          password: _password.text,
        );
      case _AuthMode.reset:
        final sent = await widget.authController.sendPasswordReset(_email.text);
        if (mounted) setState(() => _resetSent = sent);
    }
  }

  @override
  void dispose() {
    _confirmation.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.authController,
    builder: (context, child) {
      final strings = AppLocalizations.of(context);
      final busy = widget.authController.isBusy;
      final failure = widget.authController.failure;
      final title = switch (_mode) {
        _AuthMode.signIn => strings.authLoginTitle,
        _AuthMode.signUp => registrationLabel,
        _AuthMode.reset => strings.authResetTitle,
      };
      final description = switch (_mode) {
        _AuthMode.signIn => strings.authLoginDescription,
        _AuthMode.signUp => strings.authSignUpDescription,
        _AuthMode.reset => strings.authResetDescription,
      };
      final submitLabel = switch (_mode) {
        _AuthMode.signIn => strings.authSignIn,
        _AuthMode.signUp => strings.authSignUp,
        _AuthMode.reset => strings.authSendReset,
      };
      return PopScope(
        canPop: _mode == _AuthMode.signIn && !busy && widget.onBack == null,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop || busy) return;
          if (_mode == _AuthMode.signIn) {
            widget.onBack?.call();
          } else {
            _changeMode(_AuthMode.signIn);
          }
        },
        child: Scaffold(
          appBar: AppBar(
            leading: _mode == _AuthMode.signIn && widget.onBack == null
                ? null
                : IconButton(
                    tooltip: label('Kembali', 'Back'),
                    icon: const Icon(Icons.arrow_back),
                    onPressed: busy
                        ? null
                        : _mode == _AuthMode.signIn
                        ? widget.onBack
                        : () => _changeMode(_AuthMode.signIn),
                  ),
            actions: [
              const EmulatorEnvironmentBadge(),
              TextButton.icon(
                onPressed: busy || widget.localeController.isBusy
                    ? null
                    : () => widget.localeController.setLanguage(
                        label('en', 'ms'),
                      ),
                icon: const Icon(Icons.language, size: 20),
                label: Text(label('EN', 'BM')),
              ),
              const SizedBox(width: AppSpacing.small),
            ],
          ),
          body: AppPage(
            maxWidth: 460,
            children: [
              if (_mode == _AuthMode.signIn) ...[
                EntranceAnimation(
                  child: GradientBanner(
                    child: Row(
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.6, end: 1),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 900),
                          curve: Curves.elasticOut,
                          builder: (context, scale, child) =>
                              Transform.scale(scale: scale, child: child),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const AppLogo(size: 64),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.medium),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SiswaWorks',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(color: Colors.white),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                label(
                                  'Kerja sambilan kampus yang ikut jadual kuliah anda.',
                                  'Campus part-time jobs that fit your class timetable.',
                                ),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.large),
              ],
              if (_mode == _AuthMode.signUp) ...[
                EntranceAnimation(
                  child: _RegistrationHero(
                    accountType: _accountType,
                    title: title,
                    description: description,
                    label: label,
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
                EntranceAnimation(
                  index: 1,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: 'individual',
                        icon: const Icon(Icons.school_outlined),
                        label: Text(label('Pelajar', 'Student')),
                      ),
                      ButtonSegment(
                        value: 'organization',
                        icon: const Icon(Icons.apartment_outlined),
                        label: Text(label('Organisasi', 'Organisation')),
                      ),
                    ],
                    selected: {_accountType},
                    onSelectionChanged: busy
                        ? null
                        : (value) => setState(() => _accountType = value.first),
                  ),
                ),
              ] else ...[
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.small),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (_mode == _AuthMode.signUp &&
                  _accountType == 'organization') ...[
                const SizedBox(height: AppSpacing.medium),
                NoticeBanner(
                  message: label(
                    'Selepas sahkan e-mel, lengkapkan maklumat organisasi. Sediakan borang bertandatangan atau bercop untuk semakan.',
                    'After verifying your email, complete your organization details. Prepare a signed or stamped form for review.',
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.large),
              AutofillGroup(
                child: Form(
                  key: _formKey,
                  autovalidateMode: _submitted
                      ? AutovalidateMode.always
                      : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: const ValueKey('login-email'),
                        controller: _email,
                        enabled: !busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username],
                        autocorrect: false,
                        decoration: InputDecoration(
                          labelText: strings.authEmail,
                          prefixIcon: const Icon(Icons.mail_outline),
                        ),
                        validator: (value) => switch (LoginValidation.email(
                          value ?? '',
                        )) {
                          LoginFieldError.required => strings.authEmailRequired,
                          LoginFieldError.invalidEmail =>
                            strings.authEmailInvalid,
                          null => null,
                        },
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      if (_mode != _AuthMode.reset)
                        TextFormField(
                          key: const ValueKey('login-password'),
                          controller: _password,
                          enabled: !busy,
                          obscureText: _obscurePassword,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          autofillHints: [
                            _mode == _AuthMode.signUp
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: strings.authPassword,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? strings.authShowPassword
                                  : strings.authHidePassword,
                              onPressed: busy
                                  ? null
                                  : () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (LoginValidation.password(value ?? '') != null) {
                              return strings.authPasswordRequired;
                            }
                            if (_mode == _AuthMode.signUp &&
                                value!.length < 6) {
                              return strings.authWeakPassword;
                            }
                            return null;
                          },
                        ),
                      if (_mode == _AuthMode.signUp) ...[
                        const SizedBox(height: AppSpacing.medium),
                        TextFormField(
                          key: const ValueKey('signup-confirm-password'),
                          controller: _confirmation,
                          enabled: !busy,
                          obscureText: _obscurePassword,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: const [AutofillHints.newPassword],
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: strings.authConfirmPassword,
                            prefixIcon: const Icon(Icons.lock_outline),
                          ),
                          validator: (value) => value == _password.text
                              ? null
                              : strings.authPasswordMismatch,
                        ),
                      ],
                      if (_mode == _AuthMode.signIn)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: busy
                                ? null
                                : () => _changeMode(_AuthMode.reset),
                            child: Text(strings.authForgotPassword),
                          ),
                        ),
                      SizedBox(
                        height: _mode == _AuthMode.signIn
                            ? AppSpacing.small
                            : AppSpacing.large,
                      ),
                      AppPrimaryButton(
                        label: busy
                            ? (_mode == _AuthMode.signIn
                                  ? strings.authSigningIn
                                  : strings.commonLoading)
                            : submitLabel,
                        onPressed: busy ? null : _submit,
                      ),
                      if (busy) ...[
                        const SizedBox(height: AppSpacing.medium),
                        LinearProgressIndicator(
                          semanticsLabel: strings.authSigningIn,
                        ),
                      ],
                      if (_resetSent) ...[
                        const SizedBox(height: AppSpacing.medium),
                        NoticeBanner(
                          message: strings.authResetSent,
                          tone: Tone.success,
                          icon: Icons.mark_email_read_outlined,
                        ),
                      ],
                      if (failure != null) ...[
                        const SizedBox(height: AppSpacing.medium),
                        NoticeBanner(
                          message: authErrorMessage(strings, failure),
                          tone: Tone.danger,
                          icon: Icons.error_outline,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              if (_mode != _AuthMode.reset)
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : widget.authController.signInWithGoogle,
                  icon: const GoogleLogo(size: 20),
                  label: Text(strings.authGoogle),
                ),
              if (_mode == _AuthMode.signIn) ...[
                const SizedBox(height: AppSpacing.large),
                Text(
                  label('Belum ada akaun?', 'New to SiswaWorks?'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.small),
                for (final type in ['individual', 'organization']) ...[
                  _AccountTypeCard(
                    icon: type == 'individual'
                        ? Icons.school_outlined
                        : Icons.apartment_outlined,
                    title: type == 'individual'
                        ? label('Daftar individu', 'Register as an individual')
                        : label(
                            'Daftar organisasi',
                            'Register an organization',
                          ),
                    subtitle: type == 'individual'
                        ? label(
                            'Pelajar yang mahu cari kerja sambilan.',
                            'Students looking for part-time work.',
                          )
                        : label(
                            'Kelab, syarikat atau jabatan yang mahu mengupah.',
                            'Clubs, companies or offices that hire.',
                          ),
                    onTap: busy
                        ? null
                        : () {
                            _accountType = type;
                            _changeMode(_AuthMode.signUp);
                          },
                  ),
                  const SizedBox(height: AppSpacing.small),
                ],
              ] else
                TextButton(
                  onPressed: busy ? null : () => _changeMode(_AuthMode.signIn),
                  child: Text(strings.authBackToSignIn),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Gradient header for the registration form, describing the chosen
/// account type and what it unlocks.
class _RegistrationHero extends StatelessWidget {
  const _RegistrationHero({
    required this.accountType,
    required this.title,
    required this.description,
    required this.label,
  });

  final String accountType;
  final String title;
  final String description;
  final String Function(String ms, String en) label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isIndividual = accountType == 'individual';
    final perks = isIndividual
        ? [
            label('Kerja ikut jadual kuliah', 'Jobs that fit your timetable'),
            label('Mohon dengan satu ketikan', 'Apply in one tap'),
            label('Jejak status permohonan', 'Track every application'),
          ]
        : [
            label('Siarkan kerja kepada pelajar', 'Post jobs to students'),
            label('Semak dan pilih calon', 'Review and pick candidates'),
            label('Papan pemuka pengurusan', 'Manage it all in one dashboard'),
          ];
    return GradientBanner(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        alignment: Alignment.topCenter,
        child: Column(
          key: ValueKey(accountType),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    isIndividual
                        ? Icons.school_outlined
                        : Icons.apartment_outlined,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: AppSpacing.medium),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 14),
            for (final perk in perks)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        perk,
                        style: textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tappable card that opens registration for one account type.
class _AccountTypeCard extends StatelessWidget {
  const _AccountTypeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return TapScale(
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                IconTile(icon),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
