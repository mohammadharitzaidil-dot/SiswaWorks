import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final query = widget.db
        .collection('applications')
        .where('studentId', isEqualTo: widget.uid);

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.small,
            AppSpacing.medium,
            AppSpacing.small,
          ),
          child: Row(
            children: [
              for (final entry in [
                ('all', tr(context, en: 'All', ms: 'Semua')),
                ('pending', tr(context, en: 'Pending', ms: 'Menunggu')),
                ('accepted', tr(context, en: 'Accepted', ms: 'Diterima')),
                ('rejected', tr(context, en: 'Rejected', ms: 'Ditolak')),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(entry.$2),
                    selected: _statusFilter == entry.$1,
                    onSelected: (_) =>
                        setState(() => _statusFilter = entry.$1),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: query.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    tr(
                      context,
                      en: 'Could not load applications.',
                      ms: 'Permohonan gagal dimuatkan.',
                    ),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final records = snapshot.data!.docs
                  .map(JobApplicationRecord.fromFirestore)
                  .where(
                    (r) => _statusFilter == 'all' || r.status == _statusFilter,
                  )
                  .toList()
                ..sort((a, b) {
                  final aTime =
                      a.submittedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                  final bTime =
                      b.submittedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                  return bTime.compareTo(aTime);
                });

              if (records.isEmpty) {
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.large),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 48,
                          color: scheme.outline,
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Text(
                          tr(
                            context,
                            en: 'No applications in this view yet',
                            ms: 'Belum ada permohonan dalam kategori ini',
                          ),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.medium,
                  0,
                  AppSpacing.medium,
                  AppSpacing.large,
                ),
                itemCount: records.length,
                itemBuilder: (context, index) {
                  final app = records[index];
                  final chipConfig = _statusChipStyle(context, app.status);
                  return Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.small),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.medium,
                        vertical: AppSpacing.small,
                      ),
                      title: Text(
                        app.jobTitle.isEmpty
                            ? tr(context, en: 'Campus Job', ms: 'Kerja Kampus')
                            : app.jobTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            '${tr(context, en: 'Applied', ms: 'Dimohon')}: ${formatMytDateTime(app.submittedAt)} (MYT)',
                          ),
                          if (app.decidedAt != null)
                            Text(
                              '${tr(context, en: 'Decision', ms: 'Keputusan')}: ${formatMytDateTime(app.decidedAt)} (MYT)',
                            ),
                          if (app.skillIds.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: [
                                for (final sid in app.skillIds.take(3))
                                  Text(
                                    '• ${UthmCatalog.skillById(sid)?.label(context) ?? sid}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: chipConfig.bg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              chipConfig.icon,
                              size: 14,
                              color: chipConfig.fg,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              chipConfig.label,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: chipConfig.fg,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      onTap: () async {
                        // Open job detail if still accessible (open jobs).
                        try {
                          final snap = await widget.db
                              .collection('jobs')
                              .doc(app.jobId)
                              .get();
                          if (!context.mounted) return;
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
                                ),
                              ),
                            );
                          }
                        } catch (_) {
                          if (!context.mounted) return;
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
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  ({String label, Color bg, Color fg, IconData icon}) _statusChipStyle(
    BuildContext context,
    String status,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      'accepted' => (
        label: tr(context, en: 'Accepted', ms: 'Diterima'),
        bg: Colors.green.shade100,
        fg: Colors.green.shade900,
        icon: Icons.check_circle_outline,
      ),
      'rejected' => (
        label: tr(context, en: 'Rejected', ms: 'Ditolak'),
        bg: scheme.errorContainer,
        fg: scheme.onErrorContainer,
        icon: Icons.cancel_outlined,
      ),
      _ => (
        label: tr(context, en: 'Pending', ms: 'Menunggu'),
        bg: Colors.amber.shade100,
        fg: Colors.brown.shade900,
        icon: Icons.hourglass_top_rounded,
      ),
    };
  }
}
