import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../domain/job_listing.dart';
import 'job_detail_screen.dart';

class StudentApplicationsTab extends StatefulWidget {
  const StudentApplicationsTab({
    super.key,
    required this.db,
    required this.uid,
  });

  final FirebaseFirestore db;
  final String uid;

  @override
  State<StudentApplicationsTab> createState() => _StudentApplicationsTabState();
}

class _StudentApplicationsTabState extends State<StudentApplicationsTab> {
  String _statusFilter = 'all';
  int _attempt = 0;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream = _subscribe();

  Stream<QuerySnapshot<Map<String, dynamic>>> _subscribe() => widget.db
      .collection('applications')
      .where('studentId', isEqualTo: widget.uid)
      .snapshots();

  void _retry() => setState(() {
    _attempt++;
    _stream = _subscribe();
  });

  /// Opens the job if it is still readable; students lose access once the
  /// organiser closes the post.
  Future<void> _openJob(JobApplicationRecord app) async {
    try {
      final snap = await widget.db.collection('jobs').doc(app.jobId).get();
      if (!mounted) return;
      if (snap.exists) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => JobDetailScreen(
              db: widget.db,
              jobId: app.jobId,
              initialJob: JobListing.fromFirestore(snap),
              uid: widget.uid,
              isOrganization: false,
              studentSkillIds: app.skillIds.toSet(),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              en: 'This job post has been closed by the organiser.',
              ms: 'Iklan kerja ini telah ditutup oleh penganjur.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        key: ValueKey(_attempt),
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return StateMessage.error(
              context: context,
              title: tr(
                context,
                en: 'Could not load applications',
                ms: 'Permohonan gagal dimuatkan',
              ),
              onRetry: _retry,
            );
          }
          final all =
              (snapshot.data?.docs ?? const [])
                  .map(JobApplicationRecord.fromFirestore)
                  .toList()
                ..sort((a, b) {
                  final epoch = DateTime.fromMillisecondsSinceEpoch(0);
                  return (b.submittedAt ?? epoch).compareTo(
                    a.submittedAt ?? epoch,
                  );
                });
          return SkeletonSwitcher(
            loading: !snapshot.hasData,
            skeleton: const CardListSkeleton(),
            builder: (context) => _buildContent(context, all),
          );
        },
      );

  Widget _buildContent(BuildContext context, List<JobApplicationRecord> all) {
    final records = all
        .where((r) => _statusFilter == 'all' || r.status == _statusFilter)
        .toList();
    int count(String status) => status == 'all'
        ? all.length
        : all.where((r) => r.status == status).length;

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.small,
          ),
          child: Row(
            spacing: 8,
            children: [
              for (final (status, label) in [
                ('all', tr(context, en: 'All', ms: 'Semua')),
                ('pending', tr(context, en: 'Pending', ms: 'Menunggu')),
                ('accepted', tr(context, en: 'Accepted', ms: 'Diterima')),
                ('rejected', tr(context, en: 'Rejected', ms: 'Ditolak')),
              ])
                FilterChip(
                  label: Text('$label (${count(status)})'),
                  selected: _statusFilter == status,
                  onSelected: (_) => setState(() => _statusFilter = status),
                ),
            ],
          ),
        ),
        Expanded(
          child: records.isEmpty
              ? StateMessage(
                  icon: Icons.assignment_outlined,
                  title: tr(
                    context,
                    en: 'No applications in this view yet',
                    ms: 'Belum ada permohonan dalam kategori ini',
                  ),
                  message: all.isEmpty
                      ? tr(
                          context,
                          en: 'Apply for a job and follow its status here.',
                          ms: 'Mohon kerja dan pantau statusnya di sini.',
                        )
                      : null,
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.medium,
                    4,
                    AppSpacing.medium,
                    AppSpacing.large,
                  ),
                  itemCount: records.length,
                  itemBuilder: staggeredItems(
                    tapScale: true,
                    (context, index) => _ApplicationCard(
                      app: records[index],
                      onTap: () => _openJob(records[index]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.app, required this.onTap});

  final JobApplicationRecord app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final skills = [
      for (final id in app.skillIds.take(3))
        UthmCatalog.skillById(id)?.label(context) ?? id,
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.jobTitle.isEmpty
                    ? tr(context, en: 'Campus Job', ms: 'Kerja Kampus')
                    : app.jobTitle,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ApplicationStatusPill(status: app.status),
              const SizedBox(height: 12),
              InfoLine(
                icon: Icons.send_outlined,
                text:
                    '${tr(context, en: 'Applied', ms: 'Dimohon')}: '
                    '${friendlyMytDateTime(context, app.submittedAt)}',
              ),
              if (app.decidedAt != null) ...[
                const SizedBox(height: 6),
                InfoLine(
                  icon: Icons.gavel_outlined,
                  text:
                      '${tr(context, en: 'Decision', ms: 'Keputusan')}: '
                      '${friendlyMytDateTime(context, app.decidedAt)}',
                ),
              ],
              if (skills.isNotEmpty) ...[
                const SizedBox(height: 6),
                InfoLine(
                  icon: Icons.handyman_outlined,
                  text: skills.join(', '),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
