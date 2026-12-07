import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../domain/job_listing.dart';
import 'job_detail_screen.dart';
import 'job_editor_screen.dart';

class OrganiserPostsTab extends StatefulWidget {
  const OrganiserPostsTab({
    super.key,
    required this.db,
    required this.uid,
    required this.approved,
  });

  final FirebaseFirestore db;
  final String uid;
  final bool approved;

  @override
  State<OrganiserPostsTab> createState() => _OrganiserPostsTabState();
}

class _OrganiserPostsTabState extends State<OrganiserPostsTab> {
  String _statusFilter = 'all';

  Future<void> _openEditor([DocumentSnapshot<Map<String, dynamic>>? doc]) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => JobEditorScreen(
            db: widget.db,
            uid: widget.uid,
            approved: widget.approved,
            existingDoc: doc,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final postsStream = widget.db
        .collection('jobs')
        .where('ownerOrgUid', isEqualTo: widget.uid)
        .snapshots();

    return Scaffold(
      body: Column(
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
                for (final item in [
                  ('all', tr(context, en: 'All Posts', ms: 'Semua Iklan')),
                  ('open', tr(context, en: 'Open', ms: 'Dibuka')),
                  ('draft', tr(context, en: 'Drafts', ms: 'Draf')),
                  ('closed', tr(context, en: 'Closed', ms: 'Ditutup')),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(item.$2),
                      selected: _statusFilter == item.$1,
                      onSelected: (_) =>
                          setState(() => _statusFilter = item.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: postsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      tr(
                        context,
                        en: 'Could not load your job posts.',
                        ms: 'Senarai iklan anda gagal dimuatkan.',
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.where((d) {
                  final status = d.data()['status'] as String? ?? 'draft';
                  return _statusFilter == 'all' || status == _statusFilter;
                }).toList()
                  ..sort((a, b) {
                    final aUp =
                        (a.data()['updatedAt'] as Timestamp?)?.seconds ?? 0;
                    final bUp =
                        (b.data()['updatedAt'] as Timestamp?)?.seconds ?? 0;
                    return bUp.compareTo(aUp);
                  });

                if (docs.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.large),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.post_add_outlined,
                            size: 48,
                            color: scheme.outline,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          Text(
                            tr(
                              context,
                              en: 'No job posts in this filter yet',
                              ms: 'Belum ada iklan kerja dalam tapisan ini',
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
                    96,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final job = JobListing.fromFirestore(doc);
                    final cat = UthmCatalog.categoryById(job.categoryId);
                    final (statusLabel, bg, fg) = switch (job.status) {
                      'open' => (
                        tr(context, en: 'Open', ms: 'Dibuka'),
                        Colors.green.shade100,
                        Colors.green.shade900,
                      ),
                      'closed' => (
                        tr(context, en: 'Closed', ms: 'Ditutup'),
                        scheme.surfaceContainerHighest,
                        scheme.onSurfaceVariant,
                      ),
                      _ => (
                        tr(context, en: 'Draft', ms: 'Draf'),
                        Colors.amber.shade100,
                        Colors.brown.shade900,
                      ),
                    };

                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.small),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.medium,
                          vertical: AppSpacing.small,
                        ),
                        title: Text(
                          job.title.isEmpty
                              ? tr(
                                  context,
                                  en: 'Untitled Draft',
                                  ms: 'Draf Tanpa Tajuk',
                                )
                              : job.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              job.status == 'draft'
                                  ? '${job.venue.isEmpty ? 'UTHM' : job.venue}${cat != null ? ' · ${cat.label(context)}' : ''}'
                                  : '${job.venue} · ${formatMytDateTime(job.startsAt)} (MYT)',
                            ),
                            if (job.status != 'draft')
                              Text(
                                '${tr(context, en: 'Applicants', ms: 'Pemohon')}: ${job.applicantCount} · '
                                '${tr(context, en: 'Accepted', ms: 'Diterima')}: ${job.acceptedCount}/${job.requiredCount}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: scheme.primary),
                              ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            statusLabel,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: fg,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        onTap: () => job.status == 'draft'
                            ? _openEditor(doc)
                            : Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => JobDetailScreen(
                                    db: widget.db,
                                    jobId: job.id,
                                    initialJob: job,
                                    uid: widget.uid,
                                    isOrganization: true,
                                  ),
                                ),
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: Text(
          tr(context, en: 'Create Job Draft', ms: 'Cipta Draf Kerja'),
        ),
      ),
    );
  }
}
