import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/l10n/bilingual.dart';
import '../domain/class_session.dart';

class StudentTimetableTab extends StatefulWidget {
  const StudentTimetableTab({
    super.key,
    required this.db,
    required this.uid,
  });

  final FirebaseFirestore db;
  final String uid;

  @override
  State<StudentTimetableTab> createState() => _StudentTimetableTabState();
}

class _StudentTimetableTabState extends State<StudentTimetableTab> {
  bool _busy = false;
  String? _feedback;

  DocumentReference<Map<String, dynamic>> get _metaRef =>
      widget.db.collection('timetables').doc(widget.uid);

  CollectionReference<Map<String, dynamic>> get _sessionsRef =>
      _metaRef.collection('class_sessions');

  Future<void> _setConfirmed(bool confirmed) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    try {
      await _metaRef.set({
        'confirmed': confirmed,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        setState(
          () => _feedback = confirmed
              ? tr(
                  context,
                  en: 'Timetable confirmed. Conflict-free Recommended jobs are active.',
                  ms: 'Jadual telah disahkan. Cadangan kerja bebas pertembungan kini aktif.',
                )
              : tr(
                  context,
                  en: 'Timetable marked as unconfirmed for editing.',
                  ms: 'Jadual ditandakan belum disahkan untuk kemas kini.',
                ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _feedback = tr(
            context,
            en: 'Could not update timetable status. Please try again.',
            ms: 'Status jadual gagal dikemas kini. Sila cuba lagi.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteSession(ClassSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          tr(ctx, en: 'Remove class session?', ms: 'Padam sesi kuliah?'),
        ),
        content: Text(
          '${session.courseCode} · ${session.title}\n${weekdayLabel(ctx, session.dayOfWeek)} ${session.formattedTimeRange} (MYT)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(ctx, en: 'Cancel', ms: 'Batal')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(ctx, en: 'Remove', ms: 'Padam')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    try {
      await _sessionsRef.doc(session.id).delete();
    } catch (_) {
      if (mounted) {
        setState(
          () => _feedback = tr(
            context,
            en: 'Failed to remove class session.',
            ms: 'Gagal memadam sesi kuliah.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openEditor([ClassSession? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _ClassSessionEditorSheet(
        sessionsRef: _sessionsRef,
        existing: existing,
      ),
    );
    if (saved == true && mounted) {
      setState(
        () => _feedback = tr(
          context,
          en: 'Class session saved. Remember to confirm your timetable if ready.',
          ms: 'Sesi kuliah disimpan. Sahkan jadual anda apabila selesai.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _metaRef.snapshots(),
      builder: (context, metaSnap) {
        final meta = TimetableMeta.fromFirestore(metaSnap.data);
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _sessionsRef.snapshots(),
          builder: (context, sessionSnap) {
            if (metaSnap.hasError || sessionSnap.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.large),
                  child: Text(
                    tr(
                      context,
                      en: 'Could not load your timetable.',
                      ms: 'Jadual kuliah gagal dimuatkan.',
                    ),
                  ),
                ),
              );
            }
            if (!sessionSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final sessions = sessionSnap.data!.docs
                .map(ClassSession.fromFirestore)
                .toList()
              ..sort((a, b) {
                final dayCompare = a.dayOfWeek.compareTo(b.dayOfWeek);
                return dayCompare != 0
                    ? dayCompare
                    : a.startMinute.compareTo(b.startMinute);
              });

            final grouped = <int, List<ClassSession>>{};
            for (final s in sessions) {
              grouped.putIfAbsent(s.dayOfWeek, () => []).add(s);
            }

            return Scaffold(
              body: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.medium,
                  AppSpacing.medium,
                  AppSpacing.medium,
                  96,
                ),
                children: [
                  Card(
                    elevation: 0,
                    color: meta.confirmed
                        ? scheme.primaryContainer
                        : scheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.medium),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                meta.confirmed
                                    ? Icons.verified_outlined
                                    : Icons.info_outline,
                                color: meta.confirmed
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSecondaryContainer,
                              ),
                              const SizedBox(width: AppSpacing.small),
                              Expanded(
                                child: Text(
                                  meta.confirmed
                                      ? tr(
                                          context,
                                          en: 'Timetable Confirmed (MYT)',
                                          ms: 'Jadual Disahkan (MYT)',
                                        )
                                      : tr(
                                          context,
                                          en: 'Timetable Confirmation Required',
                                          ms: 'Pengesahan Jadual Diperlukan',
                                        ),
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.small),
                          Text(
                            meta.confirmed
                                ? tr(
                                    context,
                                    en: sessions.isEmpty
                                        ? 'Confirmed with 0 weekly classes (full availability).'
                                        : 'Confirmed with ${sessions.length} weekly class session(s). Clashing shifts are automatically excluded from Recommended jobs.',
                                    ms: sessions.isEmpty
                                        ? 'Disahkan dengan 0 sesi kuliah mingguan (kelapangan penuh).'
                                        : 'Disahkan dengan ${sessions.length} sesi kuliah mingguan. Syif bertembung ditapis secara automatik daripada kerja Disyorkan.',
                                  )
                                : tr(
                                    context,
                                    en: 'Add your weekly UTHM classes (or leave empty if you have 0 classes this week) and tap Confirm below to unlock Recommended jobs.',
                                    ms: 'Tambah sesi kuliah mingguan UTHM anda (atau biarkan kosong jika tiada kuliah) dan tekan Sahkan di bawah untuk mengaktifkan kerja Disyorkan.',
                                  ),
                          ),
                          if (meta.updatedAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${tr(context, en: 'Last updated', ms: 'Kemas kini terakhir')}: ${formatMytDateTime(meta.updatedAt)} (MYT)',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.medium),
                          Wrap(
                            spacing: AppSpacing.small,
                            runSpacing: AppSpacing.small,
                            children: [
                              FilledButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _setConfirmed(true),
                                icon: const Icon(Icons.check_circle_outline),
                                label: Text(
                                  sessions.isEmpty
                                      ? tr(
                                          context,
                                          en: 'Confirm Zero-Class Timetable',
                                          ms: 'Sahkan Jadual Tiada Kuliah',
                                        )
                                      : meta.confirmed
                                      ? tr(
                                          context,
                                          en: 'Re-confirm Timetable',
                                          ms: 'Sahkan Semula Jadual',
                                        )
                                      : tr(
                                          context,
                                          en: 'Confirm Timetable',
                                          ms: 'Sahkan Jadual',
                                        ),
                                ),
                              ),
                              if (meta.confirmed)
                                OutlinedButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _setConfirmed(false),
                                  child: Text(
                                    tr(
                                      context,
                                      en: 'Mark Unconfirmed',
                                      ms: 'Tandakan Belum Sah',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_feedback != null) ...[
                    const SizedBox(height: AppSpacing.small),
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainerHighest,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.medium),
                        child: Text(_feedback!),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.medium),
                  if (sessions.isEmpty)
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.large),
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_available_outlined,
                              size: 44,
                              color: scheme.primary,
                            ),
                            const SizedBox(height: AppSpacing.small),
                            Text(
                              tr(
                                context,
                                en: 'No weekly classes added yet',
                                ms: 'Tiada sesi kuliah mingguan ditambah',
                              ),
                              style: Theme.of(context).textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr(
                                context,
                                en: 'Tap "Add Class" to enter your lecture/lab slots in MYT, or confirm zero classes above.',
                                ms: 'Tekan "Tambah Kuliah" untuk memasukkan waktu kuliah/makmal dalam MYT, atau sahkan tiada kuliah di atas.',
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    for (var day = 1; day <= 7; day++)
                      if (grouped.containsKey(day)) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.small,
                            bottom: 6,
                          ),
                          child: Text(
                            weekdayLabel(context, day),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        for (final session in grouped[day]!)
                          Card(
                            margin: const EdgeInsets.only(
                              bottom: AppSpacing.small,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: scheme.secondaryContainer,
                                child: Text(
                                  weekdayLabel(context, day, short: true),
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: scheme.onSecondaryContainer,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              title: Text(
                                '${session.courseCode} · ${session.title}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                session.location.isEmpty
                                    ? '${session.formattedTimeRange} (MYT)'
                                    : '${session.formattedTimeRange} (MYT) · ${session.location}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: tr(
                                      context,
                                      en: 'Edit class',
                                      ms: 'Sunting kuliah',
                                    ),
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: _busy
                                        ? null
                                        : () => _openEditor(session),
                                  ),
                                  IconButton(
                                    tooltip: tr(
                                      context,
                                      en: 'Delete class',
                                      ms: 'Padam kuliah',
                                    ),
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: _busy
                                        ? null
                                        : () => _deleteSession(session),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                ],
              ),
              floatingActionButton: FloatingActionButton.extended(
                onPressed: _busy ? null : () => _openEditor(),
                icon: const Icon(Icons.add),
                label: Text(
                  tr(context, en: 'Add Class', ms: 'Tambah Kuliah'),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ClassSessionEditorSheet extends StatefulWidget {
  const _ClassSessionEditorSheet({
    required this.sessionsRef,
    this.existing,
  });

  final CollectionReference<Map<String, dynamic>> sessionsRef;
  final ClassSession? existing;

  @override
  State<_ClassSessionEditorSheet> createState() =>
      _ClassSessionEditorSheetState();
}

class _ClassSessionEditorSheetState extends State<_ClassSessionEditorSheet> {
  late final _codeController = TextEditingController(
    text: widget.existing?.courseCode ?? '',
  );
  late final _titleController = TextEditingController(
    text: widget.existing?.title ?? '',
  );
  late final _locationController = TextEditingController(
    text: widget.existing?.location ?? '',
  );
  late int _dayOfWeek = widget.existing?.dayOfWeek ?? DateTime.monday;
  late int _startMinute = widget.existing?.startMinute ?? 8 * 60;
  late int _endMinute = widget.existing?.endMinute ?? 10 * 60;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startMinute : _endMinute;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null || !mounted) return;
    final total = picked.hour * 60 + picked.minute;
    setState(() {
      if (isStart) {
        _startMinute = total;
        if (_endMinute <= _startMinute) {
          _endMinute = (_startMinute + 60).clamp(1, 1440);
        }
      } else {
        _endMinute = total == 0 ? 1440 : total;
      }
    });
  }

  Future<void> _save() async {
    final code = _codeController.text.trim().toUpperCase();
    final title = _titleController.text.trim();
    final location = _locationController.text.trim();

    if (code.isEmpty || code.length > 24) {
      setState(
        () => _error = tr(
          context,
          en: 'Enter a course code (e.g., BIT34103).',
          ms: 'Masukkan kod kursus (cth. BIT34103).',
        ),
      );
      return;
    }
    if (title.isEmpty || title.length > 120) {
      setState(
        () => _error = tr(
          context,
          en: 'Enter the course or lab title.',
          ms: 'Masukkan nama kursus atau makmal.',
        ),
      );
      return;
    }
    if (_startMinute >= _endMinute) {
      setState(
        () => _error = tr(
          context,
          en: 'End time must be after start time (MYT).',
          ms: 'Masa tamat mesti selepas masa mula (MYT).',
        ),
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final session = ClassSession(
        id: widget.existing?.id ?? '',
        courseCode: code,
        title: title,
        dayOfWeek: _dayOfWeek,
        startMinute: _startMinute,
        endMinute: _endMinute,
        location: location,
      );
      final target = widget.existing != null
          ? widget.sessionsRef.doc(widget.existing!.id)
          : widget.sessionsRef.doc();
      await target.set(session.toFirestore());
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            context,
            en: 'Failed to save class session. Check your connection.',
            ms: 'Gagal menyimpan sesi kuliah. Semak sambungan anda.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.medium,
        AppSpacing.medium,
        bottomInset + AppSpacing.large,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null
                  ? tr(context, en: 'Add Class Session', ms: 'Tambah Sesi Kuliah')
                  : tr(
                      context,
                      en: 'Edit Class Session',
                      ms: 'Sunting Sesi Kuliah',
                    ),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.medium),
            TextField(
              controller: _codeController,
              enabled: !_saving,
              maxLength: 24,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: tr(
                  context,
                  en: 'Course Code (e.g., BIT34103)',
                  ms: 'Kod Kursus (cth. BIT34103)',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            TextField(
              controller: _titleController,
              enabled: !_saving,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: tr(
                  context,
                  en: 'Course / Lab Name',
                  ms: 'Nama Kursus / Makmal',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            DropdownButtonFormField<int>(
              initialValue: _dayOfWeek,
              decoration: InputDecoration(
                labelText: tr(context, en: 'Day of Week', ms: 'Hari Minggu'),
              ),
              items: [
                for (var d = 1; d <= 7; d++)
                  DropdownMenuItem(
                    value: d,
                    child: Text(weekdayLabel(context, d)),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (v) {
                      if (v != null) setState(() => _dayOfWeek = v);
                    },
            ),
            const SizedBox(height: AppSpacing.medium),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : () => _pickTime(isStart: true),
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      '${tr(context, en: 'Start', ms: 'Mula')}: ${formatMinutesOfDay(_startMinute)}',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : () => _pickTime(isStart: false),
                    icon: const Icon(Icons.schedule_outlined),
                    label: Text(
                      '${tr(context, en: 'End', ms: 'Tamat')}: ${formatMinutesOfDay(_endMinute)}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.medium),
            TextField(
              controller: _locationController,
              enabled: !_saving,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: tr(
                  context,
                  en: 'Room / Building (optional)',
                  ms: 'Bilik / Bangunan (pilihan)',
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.small),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: AppSpacing.medium),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(
                _saving
                    ? tr(context, en: 'Saving…', ms: 'Menyimpan…')
                    : tr(context, en: 'Save Class', ms: 'Simpan Kuliah'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
