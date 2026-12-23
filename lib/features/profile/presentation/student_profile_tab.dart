import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../app/review_queue.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/emulator_badge.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../settings/presentation/locale_controller.dart';
import '../../settings/presentation/settings_screen.dart';

class StudentProfileTab extends StatefulWidget {
  const StudentProfileTab({
    super.key,
    required this.db,
    required this.uid,
    required this.email,
    required this.isReviewer,
    required this.localeController,
    required this.onSignOut,
    this.onOpenTutorial,
  });

  final FirebaseFirestore db;
  final String uid;
  final String? email;
  final bool isReviewer;
  final LocaleController localeController;
  final VoidCallback onSignOut;
  final VoidCallback? onOpenTutorial;

  @override
  State<StudentProfileTab> createState() => _StudentProfileTabState();
}

class _StudentProfileTabState extends State<StudentProfileTab> {
  final _nameController = TextEditingController();
  bool _initializedFromDoc = false;
  String _lastSyncedName = '';
  Set<String> _selectedSkills = {};
  Set<String> _selectedCategories = {};
  bool _dirty = false;
  bool _saving = false;
  int _attempt = 0;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _profileStream =
      _profileRef.snapshots();

  void _retry() => setState(() {
    _attempt++;
    _profileStream = _profileRef.snapshots();
  });

  void _notify(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  DocumentReference<Map<String, dynamic>> get _profileRef =>
      widget.db.collection('users').doc(widget.uid);

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _hydrateFromSnapshot(Map<String, dynamic> data) {
    final remoteName = (data['displayName'] as String? ?? '').trim();
    final remoteSkills =
        (data['skillIds'] as Iterable?)
            ?.whereType<String>()
            .where(UthmCatalog.allowedSkillIds.contains)
            .toSet() ??
        <String>{};
    final remoteCats =
        (data['preferredCategoryIds'] as Iterable?)
            ?.whereType<String>()
            .where(UthmCatalog.allowedCategoryIds.contains)
            .toSet() ??
        <String>{};

    if (!_initializedFromDoc || (!_dirty && _lastSyncedName != remoteName)) {
      _nameController.text = remoteName;
      _lastSyncedName = remoteName;
      _selectedSkills = remoteSkills;
      _selectedCategories = remoteCats;
      _initializedFromDoc = true;
    }
  }

  Future<void> _saveProfile() async {
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty || trimmedName.length > 80) {
      _notify(
        tr(
          context,
          en: 'Display name must be between 1 and 80 characters.',
          ms: 'Nama paparan mestilah antara 1 hingga 80 aksara.',
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await _profileRef.update({
        'displayName': trimmedName,
        'skillIds': _selectedSkills.toList(),
        'preferredCategoryIds': _selectedCategories.toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        setState(() {
          _dirty = false;
          _lastSyncedName = trimmedName;
        });
        _notify(
          tr(
            context,
            en: 'Profile, skills, and preferred categories saved.',
            ms: 'Profil, kemahiran, dan kategori pilihan telah disimpan.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        _notify(
          tr(
            context,
            en: 'Failed to save profile. Please check your connection.',
            ms: 'Gagal menyimpan profil. Sila semak sambungan anda.',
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
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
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
        if (!snapshot.hasData) {
          return const ProfileSkeleton();
        }
        final data = snapshot.data!.data() ?? const <String, dynamic>{};
        _hydrateFromSnapshot(data);

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.medium),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.medium),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: scheme.primary,
                                child: Text(
                                  _lastSyncedName.isEmpty
                                      ? '?'
                                      : _lastSyncedName.characters.first
                                            .toUpperCase(),
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(color: scheme.onPrimary),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.medium),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr(
                                        context,
                                        en: 'Student Account',
                                        ms: 'Akaun Pelajar',
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(color: scheme.primary),
                                    ),
                                    if (widget.email != null)
                                      Text(
                                        widget.email!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          TextField(
                            controller: _nameController,
                            enabled: !_saving,
                            maxLength: 80,
                            onChanged: (_) => setState(() => _dirty = true),
                            decoration: InputDecoration(
                              labelText: tr(
                                context,
                                en: 'Display Name',
                                ms: 'Nama Paparan',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  Text(
                    tr(
                      context,
                      en: 'My Skills (${_selectedSkills.length})',
                      ms: 'Kemahiran Saya (${_selectedSkills.length})',
                    ),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(
                      context,
                      en: 'Select the skills you have. Jobs requiring skills outside your list will show a warning before applying.',
                      ms: 'Pilih kemahiran yang anda miliki. Iklan yang memerlukan kemahiran lain akan memaparkan amaran sebelum memohon.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final skill in UthmCatalog.skills)
                        FilterChip(
                          label: Text(skill.label(context)),
                          selected: _selectedSkills.contains(skill.id),
                          onSelected: _saving
                              ? null
                              : (selected) {
                                  setState(() {
                                    _dirty = true;
                                    if (selected) {
                                      _selectedSkills.add(skill.id);
                                    } else {
                                      _selectedSkills.remove(skill.id);
                                    }
                                  });
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.large),
                  Text(
                    tr(
                      context,
                      en: 'Preferred Job Categories (${_selectedCategories.length})',
                      ms: 'Kategori Kerja Pilihan (${_selectedCategories.length})',
                    ),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(
                      context,
                      en: 'Eligible jobs in your preferred categories are prioritized in Recommended.',
                      ms: 'Kerja layak dalam kategori pilihan anda diutamakan dalam tab Disyorkan.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in UthmCatalog.categories)
                        FilterChip(
                          label: Text(category.label(context)),
                          selected: _selectedCategories.contains(category.id),
                          onSelected: _saving
                              ? null
                              : (selected) {
                                  setState(() {
                                    _dirty = true;
                                    if (selected) {
                                      _selectedCategories.add(category.id);
                                    } else {
                                      _selectedCategories.remove(category.id);
                                    }
                                  });
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.large),
                  if (widget.isReviewer)
                    Card(
                      color: scheme.tertiaryContainer,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: Icon(
                          Icons.admin_panel_settings_outlined,
                          color: scheme.onTertiaryContainer,
                        ),
                        title: Text(
                          tr(
                            context,
                            en: 'Admin: Organization Review Queue',
                            ms: 'Admin: Senarai Semakan Organisasi',
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: scheme.onTertiaryContainer,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ReviewQueue(db: widget.db, uid: widget.uid),
                          ),
                        ),
                      ),
                    ),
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
              ),
            ),
            // Appears only with unsaved edits, so saving never needs a scroll.
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: !_dirty
                  ? const SizedBox(width: double.infinity)
                  : Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        border: Border(
                          top: BorderSide(color: scheme.outlineVariant),
                        ),
                      ),
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _saveProfile,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(
                          _saving
                              ? tr(context, en: 'Saving…', ms: 'Menyimpan…')
                              : tr(
                                  context,
                                  en: 'Save Profile & Skills',
                                  ms: 'Simpan Profil & Kemahiran',
                                ),
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
