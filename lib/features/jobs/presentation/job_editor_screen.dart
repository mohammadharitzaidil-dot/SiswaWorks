import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import 'job_detail_screen.dart';

class JobEditorScreen extends StatefulWidget {
  const JobEditorScreen({
    super.key,
    required this.db,
    required this.uid,
    required this.approved,
    this.existingDoc,
  });

  final FirebaseFirestore db;
  final String uid;
  final bool approved;
  final DocumentSnapshot<Map<String, dynamic>>? existingDoc;

  @override
  State<JobEditorScreen> createState() => _JobEditorScreenState();
}

class _JobEditorScreenState extends State<JobEditorScreen> {
  late final DocumentReference<Map<String, dynamic>> _ref =
      widget.existingDoc?.reference ?? widget.db.collection('jobs').doc();
  late final Map<String, dynamic> _initial =
      widget.existingDoc?.data() ?? const <String, dynamic>{};

  late int _revision = (_initial['revision'] as num?)?.toInt() ?? 0;
  late String _payBasis = _initial['payBasis'] as String? ?? 'shift';
  late String? _selectedVenueId =
      UthmCatalog.venueById(_initial['venueId'] as String?) != null
      ? _initial['venueId'] as String
      : UthmCatalog.venues.first.id;
  late String? _selectedCategoryId =
      UthmCatalog.categoryById(_initial['categoryId'] as String?) != null
      ? _initial['categoryId'] as String
      : UthmCatalog.categories.first.id;
  late final Set<String> _requiredSkills =
      (_initial['requiredSkillIds'] as Iterable?)
          ?.whereType<String>()
          .where(UthmCatalog.allowedSkillIds.contains)
          .toSet() ??
      <String>{};

  late final _titleController = TextEditingController(
    text: _initial['title'] as String? ?? '',
  );
  late final _descriptionController = TextEditingController(
    text: _initial['description'] as String? ?? '',
  );
  late final _venueNoteController = TextEditingController(
    text: _initial['venue'] as String? ?? UthmCatalog.venues.first.nameEn,
  );
  late final _payController = TextEditingController(
    text: _initial['payAmountSen'] == null
        ? ''
        : (((_initial['payAmountSen'] as num).toInt()) / 100.0).toStringAsFixed(
            2,
          ),
  );
  late final _placesController = TextEditingController(
    text: (_initial['requiredCount'] ?? 1).toString(),
  );

  late final Map<String, Timestamp?> _dates = {
    'startsAt': _initial['startsAt'] as Timestamp?,
    'endsAt': _initial['endsAt'] as Timestamp?,
    'deadlineAt': _initial['deadlineAt'] as Timestamp?,
  };

  bool _busy = false;
  String? _message;

  /// Validation problems keyed by field, shown on the field and in the summary.
  Map<String, String> _errors = const {};
  final _errorCardKey = GlobalKey();

  void _clearErrors(Set<String> fields) {
    if (!fields.any(_errors.containsKey)) return;
    setState(
      () => _errors = {
        for (final entry in _errors.entries)
          if (!fields.contains(entry.key)) entry.key: entry.value,
      },
    );
  }

  void _showProblems({Map<String, String> errors = const {}, String? message}) {
    setState(() {
      _errors = errors;
      _message = message;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = _errorCardKey.currentContext;
      if (card == null || !card.mounted) return;
      Scrollable.ensureVisible(
        card,
        alignment: 0.3,
        duration: const Duration(milliseconds: 300),
      );
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _venueNoteController.dispose();
    _payController.dispose();
    _placesController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(String key) async {
    final baseMyt = toMyt(
      _dates[key]?.toDate() ??
          (key == 'endsAt' ? _dates['startsAt']?.toDate() : null) ??
          DateTime.now().add(const Duration(days: 1)),
    );
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(baseMyt.year, baseMyt.month, baseMyt.day),
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: baseMyt.hour, minute: baseMyt.minute),
    );
    if (time == null || !mounted) return;

    setState(() {
      _dates[key] = Timestamp.fromDate(
        fromMytComponents(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      );
    });
    _clearErrors(const {'startsAt', 'endsAt', 'deadlineAt'});
  }

  Future<void> _deleteDraft() async {
    if (_revision == 0 || _busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          tr(ctx, en: 'Delete job draft?', ms: 'Padam draf iklan ini?'),
        ),
        content: Text(
          tr(
            ctx,
            en: 'Unpublished drafts do not consume your monthly post quota.',
            ms: 'Draf yang belum diterbitkan tidak menolak kuota bulanan anda.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(ctx, en: 'Cancel', ms: 'Batal')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(ctx, en: 'Delete Draft', ms: 'Padam Draf')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await _ref.delete();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = tr(
            context,
            en: 'Could not delete draft.',
            ms: 'Gagal memadam draf.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _saveFailedText() => tr(
    context,
    en: 'Could not save. Check your connection, then reopen this draft and try again.',
    ms: 'Gagal menyimpan. Semak sambungan internet, kemudian buka semula draf ini dan cuba lagi.',
  );

  /// Every unmet publishing condition, mirroring the Firestore publish rule.
  Map<String, String> _publishErrors() {
    final startsAt = _dates['startsAt'];
    final endsAt = _dates['endsAt'];
    final deadlineAt = _dates['deadlineAt'];
    return {
      if (_titleController.text.trim().isEmpty)
        'title': tr(
          context,
          en: 'Enter a job title.',
          ms: 'Masukkan tajuk kerja.',
        ),
      if (_descriptionController.text.trim().isEmpty)
        'description': tr(
          context,
          en: 'Enter a description.',
          ms: 'Masukkan penerangan kerja.',
        ),
      if (startsAt == null)
        'startsAt': tr(
          context,
          en: 'Set the work start.',
          ms: 'Tetapkan mula kerja.',
        ),
      if (endsAt == null)
        'endsAt': tr(
          context,
          en: 'Set the work end.',
          ms: 'Tetapkan tamat kerja.',
        )
      else if (startsAt != null && endsAt.compareTo(startsAt) <= 0)
        'endsAt': tr(
          context,
          en: 'Work end must be after work start.',
          ms: 'Tamat kerja mesti selepas mula kerja.',
        ),
      if (deadlineAt == null)
        'deadlineAt': tr(
          context,
          en: 'Set the application deadline.',
          ms: 'Tetapkan tarikh tutup permohonan.',
        )
      else if (!deadlineAt.toDate().isAfter(DateTime.now()))
        'deadlineAt': tr(
          context,
          en: 'The application deadline has already passed.',
          ms: 'Tarikh tutup permohonan sudah berlalu.',
        )
      else if (startsAt != null && deadlineAt.compareTo(startsAt) > 0)
        'deadlineAt': tr(
          context,
          en: 'The application deadline must not be later than the work start.',
          ms: 'Tarikh tutup permohonan tidak boleh lewat daripada mula kerja.',
        ),
    };
  }

  Future<void> _save({required bool publish}) async {
    final count = int.tryParse(_placesController.text.trim());
    final money = _payController.text.trim();
    final errors = <String, String>{
      if (count == null || count <= 0 || count > 500)
        'places': tr(
          context,
          en: 'Enter 1 to 500 student places.',
          ms: 'Masukkan 1 hingga 500 kekosongan.',
        ),
      if (money.isNotEmpty && !RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(money))
        'pay': tr(
          context,
          en: 'Enter a valid pay amount, e.g. 50.00.',
          ms: 'Masukkan bayaran yang sah, cth. 50.00.',
        )
      else if (publish && (double.tryParse(money) ?? 0) <= 0)
        'pay': tr(
          context,
          en: 'Enter a pay amount above RM0.',
          ms: 'Masukkan bayaran melebihi RM0.',
        ),
      if (publish) ..._publishErrors(),
    };
    if (errors.isNotEmpty) {
      _showProblems(errors: errors);
      return;
    }

    final selectedVenue = UthmCatalog.venueById(_selectedVenueId);
    final venueText = _venueNoteController.text.trim().isNotEmpty
        ? _venueNoteController.text.trim()
        : (selectedVenue?.nameEn ?? '');

    final body = <String, dynamic>{
      'ownerOrgUid': widget.uid,
      'status': 'draft',
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'venue': venueText,
      if (_selectedVenueId != null) 'venueId': _selectedVenueId,
      if (_selectedCategoryId != null) 'categoryId': _selectedCategoryId,
      'requiredSkillIds': _requiredSkills.toList(),
      'payAmountSen': ((double.tryParse(money) ?? 0) * 100).round(),
      'currency': 'MYR',
      'payBasis': _payBasis,
      'requiredCount': count,
      'acceptedCount': 0,
      'applicantCount': 0,
      'startsAt': _dates['startsAt'],
      'endsAt': _dates['endsAt'],
      'deadlineAt': _dates['deadlineAt'],
      'updatedAt': FieldValue.serverTimestamp(),
    };

    setState(() {
      _busy = true;
      _message = null;
      _errors = const {};
    });
    try {
      // Include verified organization officialName if available.
      final orgSnap = await widget.db
          .collection('organization_requests')
          .doc(widget.uid)
          .get();
      final officialName = (orgSnap.data()?['officialName'] as String? ?? '')
          .trim();
      if (officialName.isNotEmpty) {
        body['organizerName'] = officialName;
      }

      if (_revision == 0) {
        await _ref.set({...body, 'revision': 1});
        _revision = 1;
      } else {
        await widget.db.runTransaction((tx) async {
          final old = (await tx.get(_ref)).data();
          if (old?['status'] != 'draft' || old?['revision'] != _revision) {
            throw StateError('stale');
          }
          tx.set(_ref, {...body, 'revision': _revision + 1});
        });
        _revision++;
      }

      if (publish) {
        final month = currentMytMonthKey();
        final usageRef = widget.db
            .collection('monthly_usage')
            .doc(widget.uid)
            .collection('months')
            .doc(month);
        final planRef = widget.db.collection('organiser_plans').doc(widget.uid);

        await widget.db.runTransaction((tx) async {
          final job = (await tx.get(_ref)).data();
          if (job?['status'] != 'draft' || job?['revision'] != _revision) {
            throw StateError('stale');
          }
          final usageSnap = await tx.get(usageRef);
          final planSnap = await tx.get(planRef);
          final now = DateTime.now();
          final planData = planSnap.data();
          final isPremium =
              planSnap.exists &&
              planData?['tier'] == 'premium' &&
              ((planData?['expiresAt'] as Timestamp?)?.toDate().isAfter(now) ??
                  false);

          final used = (usageSnap.data()?['count'] as num?)?.toInt() ?? 0;
          tx.update(_ref, {
            'status': 'open',
            'isPremiumSnapshot': isPremium,
            'publishedAt': FieldValue.serverTimestamp(),
            'publishedMonthKey': month,
            'updatedAt': FieldValue.serverTimestamp(),
            'revision': _revision + 1,
          });
          tx.set(usageRef, {
            'count': used + 1,
            'jobId': _ref.id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });

        if (mounted) {
          final title = body['title'] as String;
          Navigator.pop(context);
          final hook = JobDetailScreen.onApplicationSuccess;
          if (hook != null) {
            await hook(
              context,
              tr(context, en: 'Job Published!', ms: 'Iklan Kerja Diterbitkan!'),
              tr(
                context,
                en: '"$title" is now live for UTHM students.',
                ms: '"$title" kini dibuka kepada pelajar UTHM.',
              ),
            );
          }
          return;
        }
      }

      if (mounted) Navigator.pop(context);
    } on FirebaseException catch (error) {
      if (mounted) {
        _showProblems(
          message: error.code == 'permission-denied'
              ? tr(
                  context,
                  en: 'The server refused this request. Check your organisation approval and monthly post quota.',
                  ms: 'Permintaan ditolak oleh pelayan. Semak kelulusan organisasi dan kuota iklan bulanan anda.',
                )
              : _saveFailedText(),
        );
      }
    } catch (_) {
      if (mounted) _showProblems(message: _saveFailedText());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _revision == 0
              ? tr(context, en: 'New Job Draft', ms: 'Draf Kerja Baharu')
              : tr(context, en: 'Edit Job Draft', ms: 'Sunting Draf Kerja'),
        ),
        actions: [
          if (_revision > 0)
            IconButton(
              tooltip: tr(context, en: 'Delete draft', ms: 'Padam draf'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _deleteDraft,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.medium),
        children: [
          TextField(
            controller: _titleController,
            enabled: !_busy,
            maxLength: 160,
            onChanged: (_) => _clearErrors(const {'title'}),
            decoration: InputDecoration(
              errorText: _errors['title'],
              labelText: tr(context, en: 'Job Title', ms: 'Tajuk Kerja'),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategoryId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tr(context, en: 'Job Category', ms: 'Kategori Kerja'),
            ),
            items: [
              for (final cat in UthmCatalog.categories)
                DropdownMenuItem(
                  value: cat.id,
                  child: Text(cat.label(context)),
                ),
            ],
            onChanged: _busy
                ? null
                : (v) => setState(() => _selectedCategoryId = v),
          ),
          const SizedBox(height: AppSpacing.medium),
          DropdownButtonFormField<String>(
            initialValue: _selectedVenueId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tr(
                context,
                en: 'UTHM Campus Venue (Map & Weather Pin)',
                ms: 'Lokasi Kampus UTHM (Pin Peta & Cuaca)',
              ),
            ),
            items: [
              for (final venue in UthmCatalog.venues)
                DropdownMenuItem(
                  value: venue.id,
                  child: Text(venue.label(context)),
                ),
            ],
            onChanged: _busy
                ? null
                : (v) {
                    if (v == null) return;
                    final venue = UthmCatalog.venueById(v);
                    setState(() {
                      _selectedVenueId = v;
                      if (venue != null) {
                        _venueNoteController.text = venue.label(context);
                      }
                    });
                  },
          ),
          const SizedBox(height: AppSpacing.small),
          TextField(
            controller: _venueNoteController,
            enabled: !_busy,
            maxLength: 240,
            decoration: InputDecoration(
              labelText: tr(
                context,
                en: 'Venue Display Label / Specific Room',
                ms: 'Label Paparan Lokasi / Bilik Spesifik',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          TextField(
            controller: _descriptionController,
            enabled: !_busy,
            maxLines: 4,
            maxLength: 2000,
            onChanged: (_) => _clearErrors(const {'description'}),
            decoration: InputDecoration(
              errorText: _errors['description'],
              labelText: tr(
                context,
                en: 'Scope of Duties & Instructions',
                ms: 'Skop Tugas & Arahan',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _payController,
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => _clearErrors(const {'pay'}),
                  decoration: InputDecoration(
                    errorText: _errors['pay'],
                    errorMaxLines: 3,
                    labelText: tr(
                      context,
                      en: 'Pay Rate (RM)',
                      ms: 'Bayaran (RM)',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _payBasis,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, en: 'Pay Basis', ms: 'Kadar'),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'shift',
                      child: Text(
                        tr(context, en: 'Per Shift', ms: 'Setiap Syif'),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'hour',
                      child: Text(
                        tr(context, en: 'Per Hour', ms: 'Setiap Jam'),
                      ),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) {
                          if (v != null) setState(() => _payBasis = v);
                        },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.medium),
          TextField(
            controller: _placesController,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            onChanged: (_) => _clearErrors(const {'places'}),
            decoration: InputDecoration(
              errorText: _errors['places'],
              labelText: tr(
                context,
                en: 'Required Student Places',
                ms: 'Bilangan Pelajar Diperlukan',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(
            tr(
              context,
              en: 'Required Skills (${_requiredSkills.length})',
              ms: 'Kemahiran Diperlukan (${_requiredSkills.length})',
            ),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in UthmCatalog.skills)
                FilterChip(
                  label: Text(skill.label(context)),
                  selected: _requiredSkills.contains(skill.id),
                  onSelected: _busy
                      ? null
                      : (selected) => setState(() {
                          if (selected) {
                            _requiredSkills.add(skill.id);
                          } else {
                            _requiredSkills.remove(skill.id);
                          }
                        }),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.large),
          Text(
            tr(
              context,
              en: 'Work Period & Application Deadline (MYT)',
              ms: 'Tempoh Kerja & Tarikh Tutup Permohonan (MYT)',
            ),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              context,
              en: 'A job can last a few hours or several months. For longer jobs, the start and end times are the daily working hours.',
              ms: 'Kerja boleh berlangsung beberapa jam atau berbulan-bulan. Untuk kerja yang panjang, masa mula dan tamat ialah waktu bekerja setiap hari.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.medium),
          for (final entry in [
            ('startsAt', tr(context, en: 'Work Start', ms: 'Mula Kerja')),
            ('endsAt', tr(context, en: 'Work End', ms: 'Tamat Kerja')),
            (
              'deadlineAt',
              tr(
                context,
                en: 'Application Deadline',
                ms: 'Tarikh Tutup Permohonan',
              ),
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.medium),
              child: InkWell(
                onTap: _busy ? null : () => _pickDateTime(entry.$1),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: entry.$2,
                    errorText: _errors[entry.$1],
                    errorMaxLines: 3,
                    enabled: !_busy,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    suffixIcon: const Icon(Icons.event_outlined),
                  ),
                  child: Text(
                    _dates[entry.$1] == null
                        ? tr(
                            context,
                            en: 'Choose date & time',
                            ms: 'Pilih tarikh & masa',
                          )
                        : friendlyMytDateTime(
                            context,
                            _dates[entry.$1]!.toDate(),
                          ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.medium),
          if (_busy) const LinearProgressIndicator(),
          if (_errors.isNotEmpty || _message != null) ...[
            const SizedBox(height: AppSpacing.small),
            _ErrorCard(
              key: _errorCardKey,
              title: _errors.isNotEmpty
                  ? tr(
                      context,
                      en: 'Please fix ${_errors.length} item(s)',
                      ms: 'Sila betulkan ${_errors.length} perkara',
                    )
                  : tr(context, en: 'Something went wrong', ms: 'Ada masalah'),
              lines: _errors.isNotEmpty ? [..._errors.values] : [_message!],
            ),
          ],
          const SizedBox(height: AppSpacing.medium),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _save(publish: false),
            icon: const Icon(Icons.save_outlined),
            label: Text(tr(context, en: 'Save Draft', ms: 'Simpan Draf')),
          ),
          const SizedBox(height: AppSpacing.small),
          FilledButton.icon(
            onPressed: _busy || !widget.approved
                ? null
                : () => _save(publish: true),
            icon: const Icon(Icons.publish_outlined),
            label: Text(
              widget.approved
                  ? tr(
                      context,
                      en: 'Publish Job (Uses 1 Monthly Quota)',
                      ms: 'Terbitkan Iklan (Guna 1 Kuota Bulanan)',
                    )
                  : tr(
                      context,
                      en: 'Publish Locked Until Admin Approval',
                      ms: 'Penerbitan Dikunci Sehingga Lulus Semakan',
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.extraLarge),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({super.key, required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.medium),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.error),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: scheme.error),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        lines.length > 1 ? '• $line' : line,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onErrorContainer,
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
