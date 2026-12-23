import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/emulator_badge.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../settings/presentation/locale_controller.dart';
import '../../settings/presentation/settings_screen.dart';

class OrganiserProfileTab extends StatefulWidget {
  const OrganiserProfileTab({
    super.key,
    required this.db,
    required this.uid,
    required this.email,
    required this.localeController,
    required this.onSignOut,
    this.onOpenTutorial,
  });

  final FirebaseFirestore db;
  final String uid;
  final String? email;
  final LocaleController localeController;
  final VoidCallback onSignOut;
  final VoidCallback? onOpenTutorial;

  @override
  State<OrganiserProfileTab> createState() => _OrganiserProfileTabState();
}

class _OrganiserProfileTabState extends State<OrganiserProfileTab> {
  final _displayNameController = TextEditingController();
  bool _hydrated = false;
  int _attempt = 0;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _orgStream =
      _orgRequestRef.snapshots();
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _userStream = _userRef
      .snapshots();

  void _retry() => setState(() {
    _attempt++;
    _orgStream = _orgRequestRef.snapshots();
    _userStream = _userRef.snapshots();
  });

  bool _saving = false;
  String? _statusMessage;

  DocumentReference<Map<String, dynamic>> get _userRef =>
      widget.db.collection('users').doc(widget.uid);

  DocumentReference<Map<String, dynamic>> get _orgRequestRef =>
      widget.db.collection('organization_requests').doc(widget.uid);

  @override
  void dispose() {
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _saveDisplayName() async {
    final trimmed = _displayNameController.text.trim();
    if (trimmed.isEmpty || trimmed.length > 80) {
      setState(
        () => _statusMessage = tr(
          context,
          en: 'Account display name must be 1–80 characters.',
          ms: 'Nama paparan akaun mestilah 1–80 aksara.',
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _statusMessage = null;
    });
    try {
      await _userRef.update({
        'displayName': trimmed,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        setState(
          () => _statusMessage = tr(
            context,
            en: 'Display name updated.',
            ms: 'Nama paparan telah dikemas kini.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _statusMessage = tr(
            context,
            en: 'Could not update display name.',
            ms: 'Gagal mengemas kini nama paparan.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      key: ValueKey(_attempt),
      stream: _orgStream,
      builder: (context, orgSnap) {
        final orgData = orgSnap.data?.data() ?? const <String, dynamic>{};
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _userStream,
          builder: (context, userSnap) {
            if (orgSnap.hasError || userSnap.hasError) {
              return StateMessage.error(
                context: context,
                title: tr(
                  context,
                  en: 'Could not load profile',
                  ms: 'Profil gagal dimuatkan',
                ),
                onRetry: _retry,
              );
            }
            if (!orgSnap.hasData || !userSnap.hasData) {
              return const ProfileSkeleton();
            }
            final userData = userSnap.data?.data() ?? const <String, dynamic>{};
            if (!_hydrated && userSnap.hasData) {
              _displayNameController.text =
                  (userData['displayName'] as String? ?? '').trim();
              _hydrated = true;
            }
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.medium),
              children: [
                Card(
                  color: scheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.medium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              color: scheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: AppSpacing.small),
                            Expanded(
                              child: Text(
                                (orgData['officialName'] as String? ??
                                    tr(
                                      context,
                                      en: 'Verified Organization',
                                      ms: 'Organisasi Disahkan',
                                    )),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: scheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.small),
                        if (widget.email != null)
                          Text(
                            widget.email!,
                            style: TextStyle(color: scheme.onPrimaryContainer),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          '${tr(context, en: 'Type', ms: 'Jenis')}: ${orgData['organizationType'] ?? '—'} · '
                          '${tr(context, en: 'Affiliation', ms: 'Afiliasi')}: ${(orgData['affiliation'] as String? ?? '').isEmpty ? 'UTHM' : orgData['affiliation']}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onPrimaryContainer),
                        ),
                        Text(
                          '${tr(context, en: 'Representative', ms: 'Wakil')}: ${orgData['representativeName'] ?? '—'} (${orgData['representativePosition'] ?? '—'})',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
                TextField(
                  controller: _displayNameController,
                  enabled: !_saving,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: tr(
                      context,
                      en: 'Contact Display Name',
                      ms: 'Nama Paparan Wakil',
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.small),
                FilledButton.icon(
                  onPressed: _saving ? null : _saveDisplayName,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    tr(
                      context,
                      en: 'Update Display Name',
                      ms: 'Kemas Kini Nama Paparan',
                    ),
                  ),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: AppSpacing.small),
                  NoticeBanner(message: _statusMessage!),
                ],
                const SizedBox(height: AppSpacing.large),
                Card(
                  child: Column(
                    children: [
                      if (widget.onOpenTutorial != null) ...[
                        ListTile(
                          leading: const Icon(Icons.play_circle_outline),
                          title: Text(
                            tr(
                              context,
                              en: 'Help & App Video Tutorial',
                              ms: 'Bantuan & Video Tutorial Aplikasi',
                            ),
                          ),
                          subtitle: Text(
                            tr(
                              context,
                              en: 'Watch a quick walkthrough of SiswaWorks features',
                              ms: 'Tonton panduan pantas ciri-ciri SiswaWorks',
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: widget.onOpenTutorial,
                        ),
                        const Divider(height: 1),
                      ],
                      ListTile(
                        leading: const Icon(Icons.language_outlined),
                        title: Text(
                          tr(
                            context,
                            en: 'Language & Settings',
                            ms: 'Bahasa & Tetapan',
                          ),
                        ),
                        subtitle: Text(
                          widget.localeController.locale.languageCode == 'ms'
                              ? 'Bahasa Melayu'
                              : 'English',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SettingsScreen(
                              localeController: widget.localeController,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
                OutlinedButton.icon(
                  onPressed: _saving ? null : widget.onSignOut,
                  icon: const Icon(Icons.logout),
                  label: Text(tr(context, en: 'Sign out', ms: 'Log keluar')),
                ),
                const SizedBox(height: AppSpacing.small),
                const Center(
                  child: EmulatorEnvironmentBadge(showLiveLabel: true),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
