import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../domain/job_listing.dart';
import '../domain/job_matching_engine.dart';
import 'job_external_services_card.dart';
import 'organiser_candidates_screen.dart';
import '../../notifications/data/inbox_repository.dart';

/// Optional builder hook used in Step 4 (OpenStreetMap & Open-Meteo) and Step 5 (Celebration modal).
typedef JobExternalServicesBuilder = Widget Function(
  BuildContext context,
  JobListing job,
);

typedef JobSuccessCallback = Future<void> Function(
  BuildContext context,
  String title,
  String subtitle,
);

class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({
    super.key,
    required this.db,
    required this.jobId,
    required this.uid,
    required this.isOrganization,
    this.initialJob,
    this.evaluation,
    this.studentSkillIds = const {},
  });

  static JobExternalServicesBuilder? externalServicesBuilder;
  static JobSuccessCallback? onApplicationSuccess;

  final FirebaseFirestore db;
  final String jobId;
  final String uid;
  final bool isOrganization;
  final JobListing? initialJob;
  final JobMatchEvaluation? evaluation;
  final Set<String> studentSkillIds;

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  int _attempt = 0;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _jobStream = _jobRef
      .snapshots();
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _appStream = _appRef
      .snapshots();

  void _retry() => setState(() {
    _attempt++;
    _jobStream = _jobRef.snapshots();
    _appStream = _appRef.snapshots();
  });

  bool _busy = false;
  String? _message;

  DocumentReference<Map<String, dynamic>> get _jobRef =>
      widget.db.collection('jobs').doc(widget.jobId);

  DocumentReference<Map<String, dynamic>> get _appRef =>
      widget.db.collection('applications').doc('${widget.jobId}_${widget.uid}');

  Future<bool> _confirmWarningIfNeeded(JobListing job) async {
    final eval = widget.evaluation;
    if (eval == null || !eval.requiresApplyWarning) return true;

    final reasons = <String>[];
    if (!eval.timetableConfirmed) {
      reasons.add(
        tr(
          context,
          en: '• Your weekly class timetable has not been confirmed yet.',
          ms: '• Jadual kuliah mingguan anda belum disahkan.',
        ),
      );
    }
    for (final clash in eval.clashingSessions) {
      reasons.add(
        tr(
          context,
          en: '• Clashes with ${clash.courseCode} (${clash.title}) on ${weekdayLabel(context, clash.dayOfWeek)} ${clash.formattedTimeRange} (MYT).',
          ms: '• Bertembung dengan kuliah ${clash.courseCode} (${clash.title}) pada ${weekdayLabel(context, clash.dayOfWeek)} ${clash.formattedTimeRange} (MYT).',
        ),
      );
    }
    if (eval.hasMissingSkills) {
      final names = eval.missingSkillIds
          .map((id) => UthmCatalog.skillById(id)?.label(context) ?? id)
          .join(', ');
      reasons.add(
        tr(
          context,
          en: '• Missing required skill(s): $names.',
          ms: '• Kemahiran diperlukan belum lengkap: $names.',
        ),
      );
    }

    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(ctx).colorScheme.error,
          size: 36,
        ),
        title: Text(
          tr(
            ctx,
            en: 'Eligibility & Clash Warning',
            ms: 'Amaran Kelayakan & Pertembungan',
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  ctx,
                  en: 'This shift does not fully match your confirmed schedule or skills:',
                  ms: 'Syif ini mempunyai isu dengan jadual atau kemahiran anda:',
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              for (final line in reasons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(line),
                ),
              const SizedBox(height: AppSpacing.small),
              Text(
                tr(
                  ctx,
                  en: 'Do you still want to submit your application to the organiser?',
                  ms: 'Adakah anda masih mahu menghantar permohonan kepada penganjur?',
                ),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(ctx, en: 'Cancel', ms: 'Batal')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(ctx, en: 'Apply Anyway', ms: 'Teruskan Memohon')),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  Future<void> _apply(JobListing job) async {
    if (_busy) return;
    final confirmed = await _confirmWarningIfNeeded(job);
    if (!confirmed || !mounted) return;

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      var newlyCreated = false;
      var organiserUid = '';
      var jobTitle = '';
      var studentName = '';
      await widget.db.runTransaction((tx) async {
        if ((await tx.get(_appRef)).exists) return;
        final d = (await tx.get(_jobRef)).data();
        final now = DateTime.now();
        if (d == null ||
            d['status'] != 'open' ||
            !(d['deadlineAt'] as Timestamp).toDate().isAfter(now) ||
            !(d['startsAt'] as Timestamp).toDate().isAfter(now) ||
            (d['acceptedCount'] as num).toInt() >=
                (d['requiredCount'] as num).toInt()) {
          throw StateError('closed');
        }
        final profile = (await tx.get(
          widget.db.collection('users').doc(widget.uid),
        )).data()!;
        tx.set(_appRef, {
          'jobId': widget.jobId,
          'studentId': widget.uid,
          'ownerOrgUid': d['ownerOrgUid'],
          'jobTitle': d['title'],
          'displayName': profile['displayName'],
          'skillIds': profile['skillIds'] ?? [],
          'selectedExperienceSnapshot': [],
          'status': 'pending',
          'submittedAt': FieldValue.serverTimestamp(),
        });
        tx.update(_jobRef, {
          'applicantCount': (d['applicantCount'] as num).toInt() + 1,
        });
        organiserUid = d['ownerOrgUid'] as String;
        jobTitle = d['title'] as String;
        studentName = profile['displayName'] as String? ?? '';
        newlyCreated = true;
      });

      if (newlyCreated) {
        unawaited(
          InboxRepository(widget.db).notifyApplicationSubmitted(
            organiserUid: organiserUid,
            applicationId: _appRef.id,
            jobId: widget.jobId,
            jobTitle: jobTitle,
            studentName: studentName,
            senderUid: widget.uid,
          ),
        );
      }

      if (newlyCreated && mounted) {
        final hook = JobDetailScreen.onApplicationSuccess;
        if (hook != null) {
          await hook(
            context,
            tr(
              context,
              en: 'Application Submitted!',
              ms: 'Permohonan Berjaya Dihantar!',
            ),
            tr(
              context,
              en: 'Your application for "${job.title}" is now pending organiser review.',
              ms: 'Permohonan anda untuk "${job.title}" kini menunggu semakan penganjur.',
            ),
          );
        }
      }
    } on StateError {
      if (mounted) {
        setState(
          () => _message = tr(
            context,
            en: 'Applications for this job are closed.',
            ms: 'Permohonan bagi kerja ini telah ditutup.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = tr(
            context,
            en: 'Could not submit application. Check your connection and job status.',
            ms: 'Gagal menghantar permohonan. Semak sambungan dan status iklan.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _closeJob(JobListing job) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          tr(ctx, en: 'Close this job post?', ms: 'Tutup iklan kerja ini?'),
        ),
        content: Text(
          tr(
            ctx,
            en: 'Students will no longer be able to apply once closed. Existing applications remain accessible.',
            ms: 'Pelajar tidak lagi boleh memohon selepas iklan ditutup. Senarai pemohon sedia ada kekal boleh disemak.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(ctx, en: 'Cancel', ms: 'Batal')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(ctx, en: 'Close Job', ms: 'Tutup Iklan')),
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
      await widget.db.runTransaction((tx) async {
        final current = (await tx.get(_jobRef)).data();
        if (current == null || current['status'] != 'open') {
          throw StateError('not-open');
        }
        final rev = (current['revision'] as num?)?.toInt() ?? 1;
        tx.update(_jobRef, {
          'status': 'closed',
          'closedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'revision': rev + 1,
        });
      });
      if (mounted) {
        setState(
          () => _message = tr(
            context,
            en: 'Job post closed.',
            ms: 'Iklan kerja telah ditutup.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = tr(
            context,
            en: 'Failed to close job post.',
            ms: 'Gagal menutup iklan kerja.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      key: ValueKey(_attempt),
      stream: _jobStream,
      builder: (context, snapshot) {
        final job = snapshot.hasData && snapshot.data!.exists
            ? JobListing.fromFirestore(snapshot.data!)
            : widget.initialJob;
        if (job == null) {
          return Scaffold(
            appBar: AppBar(),
            body: snapshot.hasError
                ? StateMessage.error(
                    context: context,
                    title: tr(
                      context,
                      en: 'Could not load this job',
                      ms: 'Kerja ini gagal dimuatkan',
                    ),
                    onRetry: _retry,
                  )
                : const JobDetailSkeleton(),
          );
        }

        final category = UthmCatalog.categoryById(job.categoryId);
        final venueObj = UthmCatalog.resolveVenue(
          venueId: job.venueId,
          venueName: job.venue,
        );
        final payBasisLabel = job.payBasis == 'hour'
            ? tr(context, en: 'per hour', ms: 'setiap jam')
            : tr(context, en: 'per shift', ms: 'setiap syif');

        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, en: 'Job Details', ms: 'Butiran Kerja')),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.medium),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.medium),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconTile(categoryIcon(job.categoryId), size: 54),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  job.title.isEmpty
                                      ? tr(
                                          context,
                                          en: 'Untitled Job',
                                          ms: 'Kerja Tanpa Tajuk',
                                        )
                                      : job.title,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                if ((job.organizerName ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    job.organizerName!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          JobStatusPill(status: job.status),
                          if (job.isPremiumSnapshot ||
                              (widget.evaluation?.isOrganiserPremium ?? false))
                            StatusPill(
                              icon: Icons.workspace_premium,
                              tone: Tone.premium,
                              label: tr(
                                context,
                                en: 'Featured Organiser',
                                ms: 'Penganjur Pilihan',
                              ),
                            ),
                          if (category != null)
                            StatusPill(
                              tone: Tone.neutral,
                              label: category.label(context),
                            ),
                        ],
                      ),
                      const Divider(height: AppSpacing.extraLarge),
                      _DetailRow(
                        icon: Icons.payments_outlined,
                        label: tr(context, en: 'Pay', ms: 'Bayaran'),
                        value:
                            'RM ${job.payAmountRm.toStringAsFixed(2)} $payBasisLabel',
                        emphasized: true,
                      ),
                      _DetailRow(
                        icon: Icons.schedule,
                        label: tr(
                          context,
                          en: 'Work Period (MYT)',
                          ms: 'Tempoh Kerja (MYT)',
                        ),
                        value: friendlyMytShift(
                          context,
                          job.startsAt,
                          job.endsAt,
                        ),
                      ),
                      _DetailRow(
                        icon: Icons.place_outlined,
                        label: tr(context, en: 'Campus Venue', ms: 'Lokasi'),
                        value:
                            '${job.venue} (${venueObj.isOutdoor ? tr(context, en: 'Outdoor', ms: 'Luar') : tr(context, en: 'Indoor', ms: 'Dalam')})',
                      ),
                      _DetailRow(
                        icon: Icons.hourglass_bottom,
                        label: tr(
                          context,
                          en: 'Apply Before (MYT)',
                          ms: 'Tarikh Tutup (MYT)',
                        ),
                        value: friendlyMytDateTime(context, job.deadlineAt),
                      ),
                      _DetailRow(
                        icon: Icons.people_outline,
                        label: tr(
                          context,
                          en: 'Quota & Intake',
                          ms: 'Kuota & Pengambilan',
                        ),
                        // Students see only filled places; the applicant total
                        // is for the organiser, since applications may exceed
                        // the places while some are still to be rejected.
                        value: widget.isOrganization
                            ? '${tr(context, en: 'Accepted', ms: 'Diterima')}: ${job.acceptedCount}/${job.requiredCount} · '
                                  '${tr(context, en: 'Applicants', ms: 'Pemohon')}: ${job.applicantCount}'
                            : tr(
                                context,
                                en: '${job.acceptedCount}/${job.requiredCount} places filled · ${job.requiredCount - job.acceptedCount} left',
                                ms: '${job.acceptedCount}/${job.requiredCount} tempat diisi · baki ${job.requiredCount - job.acceptedCount}',
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              Text(
                tr(context, en: 'Scope of Work', ms: 'Skop Tugas'),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(job.description),
              if (job.requiredSkillIds.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.medium),
                Text(
                  tr(
                    context,
                    en: 'Required Skills',
                    ms: 'Kemahiran Diperlukan',
                  ),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final sid in job.requiredSkillIds)
                      Chip(
                        avatar: widget.isOrganization
                            ? null
                            : Icon(
                                widget.studentSkillIds.contains(sid)
                                    ? Icons.check_circle
                                    : Icons.warning_amber_rounded,
                                size: 16,
                                color: widget.studentSkillIds.contains(sid)
                                    ? Colors.green.shade700
                                    : scheme.error,
                              ),
                        label: Text(
                          UthmCatalog.skillById(sid)?.label(context) ?? sid,
                        ),
                      ),
                  ],
                ),
              ],
              if (!widget.isOrganization &&
                  (widget.evaluation?.requiresApplyWarning ?? false)) ...[
                const SizedBox(height: AppSpacing.medium),
                NoticeBanner(
                  tone: Tone.danger,
                  icon: Icons.warning_amber_rounded,
                  message: tr(
                    context,
                    en: 'Note: You have a schedule clash, missing skill, or unconfirmed timetable. Applying will prompt a confirmation dialog.',
                    ms: 'Nota: Terdapat pertembungan kuliah, kekurangan kemahiran, atau jadual belum sah. Pengesahan tambahan akan dipaparkan semasa memohon.',
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.medium),
              (JobDetailScreen.externalServicesBuilder != null
                  ? JobDetailScreen.externalServicesBuilder!(context, job)
                  : JobExternalServicesCard(job: job)),
            ],
          ),
          bottomNavigationBar: _ActionBar(
            children: [
              if (_message != null) ...[
                NoticeBanner(message: _message!),
                const SizedBox(height: 12),
              ],
              if (widget.isOrganization) ...[
                FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrganiserCandidatesScreen(
                        db: widget.db,
                        uid: widget.uid,
                        jobId: job.id,
                        jobTitle: job.title,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.people_alt_outlined),
                  label: Text(
                    tr(
                      context,
                      en: 'Review Candidates (${job.applicantCount})',
                      ms: 'Semak Calon (${job.applicantCount})',
                    ),
                  ),
                ),
                if (job.status == 'open') ...[
                  const SizedBox(height: AppSpacing.small),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _closeJob(job),
                    icon: const Icon(Icons.lock_outline),
                    label: Text(
                      tr(
                        context,
                        en: 'Close Job Intake',
                        ms: 'Tutup Pengambilan Kerja',
                      ),
                    ),
                  ),
                ],
              ] else
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: _appStream,
                  builder: (context, appSnap) {
                    if (appSnap.hasError) {
                      return Text(
                        tr(
                          context,
                          en: 'Could not load your application status.',
                          ms: 'Status permohonan gagal dimuatkan.',
                        ),
                      );
                    }
                    if (!appSnap.hasData) {
                      return const SkeletonShimmer(
                        child: SkeletonBox(height: 50, radius: 12),
                      );
                    }
                    if (appSnap.data!.exists) {
                      final status =
                          appSnap.data!.data()?['status'] as String? ??
                          'pending';
                      final statusText = switch (status) {
                        'accepted' => tr(
                          context,
                          en: 'Application Accepted',
                          ms: 'Permohonan Diterima',
                        ),
                        'rejected' => tr(
                          context,
                          en: 'Application Not Selected',
                          ms: 'Permohonan Tidak Berjaya',
                        ),
                        _ => tr(
                          context,
                          en: 'Application Submitted · Pending Organiser Decision',
                          ms: 'Permohonan Dihantar · Menunggu Keputusan Penganjur',
                        ),
                      };
                      return switch (status) {
                        'accepted' => NoticeBanner(
                          message: statusText,
                          tone: Tone.success,
                          icon: Icons.check_circle_outline,
                        ),
                        'rejected' => NoticeBanner(
                          message: statusText,
                          tone: Tone.danger,
                          icon: Icons.cancel_outlined,
                        ),
                        _ => NoticeBanner(
                          message: statusText,
                          tone: Tone.warning,
                          icon: Icons.hourglass_top_rounded,
                        ),
                      };
                    }
                    final open = job.isOpenForIntake(DateTime.now());
                    return FilledButton.icon(
                      onPressed: _busy || !open || snapshot.hasError
                          ? null
                          : () => _apply(job),
                      icon: const Icon(Icons.send_outlined),
                      label: Text(
                        open
                            ? tr(
                                context,
                                en: 'Apply for This Job',
                                ms: 'Mohon Kerja Ini',
                              )
                            : tr(
                                context,
                                en: 'Applications Closed',
                                ms: 'Permohonan Ditutup',
                              ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Keeps the primary action reachable without scrolling past the map.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  style: emphasized
                      ? textTheme.titleMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w800,
                        )
                      : textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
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
