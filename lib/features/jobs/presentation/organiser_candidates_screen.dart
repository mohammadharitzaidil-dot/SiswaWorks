import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../domain/job_listing.dart';
import '../../notifications/data/inbox_repository.dart';

class OrganiserCandidatesScreen extends StatefulWidget {
  const OrganiserCandidatesScreen({
    super.key,
    required this.db,
    required this.uid,
    required this.jobId,
    this.jobTitle = '',
  });

  final FirebaseFirestore db;
  final String uid;
  final String jobId;
  final String jobTitle;

  @override
  State<OrganiserCandidatesScreen> createState() =>
      _OrganiserCandidatesScreenState();
}

class _OrganiserCandidatesScreenState extends State<OrganiserCandidatesScreen> {
  int _attempt = 0;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _jobStream = _jobRef
      .snapshots();
  late Stream<QuerySnapshot<Map<String, dynamic>>> _candidatesStream =
      _subscribeCandidates();

  Stream<QuerySnapshot<Map<String, dynamic>>> _subscribeCandidates() => widget
      .db
      .collection('applications')
      .where('ownerOrgUid', isEqualTo: widget.uid)
      .where('jobId', isEqualTo: widget.jobId)
      .snapshots();

  void _retry() => setState(() {
    _attempt++;
    _jobStream = _jobRef.snapshots();
    _candidatesStream = _subscribeCandidates();
  });

  String? _busyApplicationId;
  String? _errorMessage;

  DocumentReference<Map<String, dynamic>> get _jobRef =>
      widget.db.collection('jobs').doc(widget.jobId);

  Future<void> _decide(JobApplicationRecord app, bool accept) async {
    if (_busyApplicationId != null) return;
    setState(() {
      _busyApplicationId = app.id;
      _errorMessage = null;
    });
    try {
      final appRef = widget.db.collection('applications').doc(app.id);
      var jobTitle = '';
      var organiserName = '';
      await widget.db.runTransaction((tx) async {
        final appSnap = await tx.get(appRef);
        final jobSnap = await tx.get(_jobRef);
        final appData = appSnap.data();
        final jobData = jobSnap.data();

        if (appData == null ||
            jobData == null ||
            appData['status'] != 'pending') {
          throw StateError('stale');
        }

        jobTitle = appData['jobTitle'] as String? ?? '';
        organiserName = jobData['organizerName'] as String? ?? '';
        final acceptedCount = (jobData['acceptedCount'] as num?)?.toInt() ?? 0;
        final requiredCount = (jobData['requiredCount'] as num?)?.toInt() ?? 1;

        if (accept) {
          if (acceptedCount >= requiredCount) {
            throw StateError('quota-full');
          }
          tx.update(appRef, {
            'status': 'accepted',
            'decidedAt': FieldValue.serverTimestamp(),
          });
          tx.update(_jobRef, {
            'acceptedCount': acceptedCount + 1,
            'lastAcceptedStudentId': app.studentId,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          tx.update(appRef, {
            'status': 'rejected',
            'decidedAt': FieldValue.serverTimestamp(),
          });
        }
      });
      unawaited(
        InboxRepository(widget.db).notifyApplicationDecision(
          studentUid: app.studentId,
          applicationId: app.id,
          jobId: _jobRef.id,
          jobTitle: jobTitle,
          organiserName: organiserName,
          accepted: accept,
          senderUid: widget.uid,
        ),
      );
    } on StateError catch (e) {
      if (mounted) {
        setState(
          () => _errorMessage = e.message == 'quota-full'
              ? tr(
                  context,
                  en: 'All required places for this job have already been filled.',
                  ms: 'Semua kekosongan bagi kerja ini telah pun dipenuhi.',
                )
              : tr(
                  context,
                  en: 'This application has already been decided.',
                  ms: 'Keputusan bagi permohonan ini telah dibuat.',
                ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = tr(
            context,
            en: 'Failed to update decision. Check your connection and approval status.',
            ms: 'Gagal mengemas kini keputusan. Semak sambungan dan status kelulusan anda.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyApplicationId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.jobTitle.isEmpty
              ? tr(context, en: 'Candidates', ms: 'Senarai Calon')
              : '${tr(context, en: 'Candidates', ms: 'Calon')}: ${widget.jobTitle}',
        ),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey(_attempt),
        stream: _jobStream,
        builder: (context, jobSnap) {
          final job = jobSnap.hasData && jobSnap.data!.exists
              ? JobListing.fromFirestore(jobSnap.data!)
              : null;
          final spotsFull =
              job != null && job.acceptedCount >= job.requiredCount;

          return Column(
            children: [
              if (job != null)
                Container(
                  width: double.infinity,
                  color: scheme.surfaceContainerHighest,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                    vertical: AppSpacing.small,
                  ),
                  child: Text(
                    '${tr(context, en: 'Filled Places', ms: 'Tempat Diisi')}: ${job.acceptedCount} / ${job.requiredCount} · '
                    '${tr(context, en: 'Total Applicants', ms: 'Jumlah Pemohon')}: ${job.applicantCount}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  color: scheme.errorContainer,
                  padding: const EdgeInsets.all(AppSpacing.small),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                ),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _candidatesStream,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return StateMessage.error(
                        context: context,
                        title: tr(
                          context,
                          en: 'Could not load candidates',
                          ms: 'Senarai calon gagal dimuatkan',
                        ),
                        onRetry: _retry,
                      );
                    }
                    if (!snap.hasData) {
                      return const CardListSkeleton(leading: true);
                    }
                    final records =
                        snap.data!.docs
                            .map(JobApplicationRecord.fromFirestore)
                            .toList()
                          ..sort((a, b) {
                            final aT =
                                a.submittedAt ??
                                DateTime.fromMillisecondsSinceEpoch(0);
                            final bT =
                                b.submittedAt ??
                                DateTime.fromMillisecondsSinceEpoch(0);
                            return bT.compareTo(aT);
                          });

                    if (records.isEmpty) {
                      return StateMessage(
                        icon: Icons.people_outline,
                        title: tr(
                          context,
                          en: 'No student applications yet',
                          ms: 'Belum ada permohonan pelajar',
                        ),
                        message: tr(
                          context,
                          en: 'New applicants appear here automatically.',
                          ms: 'Pemohon baharu akan dipaparkan di sini secara automatik.',
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.medium),
                      itemCount: records.length,
                      itemBuilder: staggeredItems((context, index) {
                        final app = records[index];
                        final isBusy = _busyApplicationId == app.id;
                        return Card(
                          margin: const EdgeInsets.only(
                            bottom: AppSpacing.small,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.medium),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: scheme.primaryContainer,
                                      child: Text(
                                        app.displayName.isEmpty
                                            ? '?'
                                            : app.displayName[0].toUpperCase(),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.small),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            app.displayName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          Text(
                                            '${tr(context, en: 'Applied', ms: 'Dimohon')}: ${friendlyMytDateTime(context, app.submittedAt)}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ApplicationStatusPill(status: app.status),
                                if (app.skillIds.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.small),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final sid in app.skillIds)
                                        Chip(
                                          visualDensity: VisualDensity.compact,
                                          avatar:
                                              (job?.requiredSkillIds.contains(
                                                    sid,
                                                  ) ??
                                                  false)
                                              ? Icon(
                                                  Icons.star,
                                                  size: 14,
                                                  color: scheme.primary,
                                                )
                                              : null,
                                          label: Text(
                                            UthmCatalog.skillById(sid)
                                                    ?.label(context) ??
                                                sid,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                                if (app.status == 'pending') ...[
                                  const SizedBox(height: AppSpacing.medium),
                                  Wrap(
                                    spacing: AppSpacing.small,
                                    runSpacing: AppSpacing.small,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: isBusy
                                            ? null
                                            : () => _decide(app, false),
                                        icon: const Icon(Icons.close),
                                        label: Text(
                                          tr(
                                            context,
                                            en: 'Reject',
                                            ms: 'Tolak',
                                          ),
                                        ),
                                      ),
                                      FilledButton.icon(
                                        onPressed: isBusy || spotsFull
                                            ? null
                                            : () => _decide(app, true),
                                        icon: const Icon(Icons.check),
                                        label: Text(
                                          tr(
                                            context,
                                            en: 'Accept',
                                            ms: 'Terima',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
