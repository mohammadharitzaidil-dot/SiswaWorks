import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../data/sample_jobs.dart';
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
  int _attempt = 0;
  bool _addingSamples = false;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _postsStream = _subscribe();

  Stream<QuerySnapshot<Map<String, dynamic>>> _subscribe() => widget.db
      .collection('jobs')
      .where('ownerOrgUid', isEqualTo: widget.uid)
      .snapshots();

  void _retry() => setState(() {
    _attempt++;
    _postsStream = _subscribe();
  });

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

  Future<void> _addSamples() async {
    setState(() => _addingSamples = true);
    var added = true;
    try {
      await createSampleDrafts(widget.db, widget.uid);
    } catch (error) {
      debugPrint('Sample jobs not added: $error');
      added = false;
    }
    if (!mounted) return;
    setState(() => _addingSamples = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? tr(
                  context,
                  en: '${sampleJobs.length} sample drafts added. Review and publish them.',
                  ms: '${sampleJobs.length} draf contoh ditambah. Semak dan terbitkan.',
                )
              : tr(
                  context,
                  en: 'Could not add the sample jobs. Check your connection and try again.',
                  ms: 'Gagal menambah contoh job. Semak sambungan dan cuba lagi.',
                ),
        ),
      ),
    );
  }

  /// Debug builds only, and hidden once the samples exist so they are not
  /// added twice.
  Widget _sampleButton() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    key: ValueKey('samples-$_attempt'),
    stream: _postsStream,
    builder: (context, snapshot) {
      final docs = snapshot.data?.docs;
      if (docs == null ||
          docs.any(
            (doc) => (doc.data()['description'] as String? ?? '').startsWith(
              sampleJobMarker,
            ),
          )) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.medium,
          0,
          AppSpacing.medium,
          AppSpacing.small,
        ),
        child: OutlinedButton.icon(
          onPressed: _addingSamples ? null : _addSamples,
          icon: const Icon(Icons.playlist_add),
          label: Text(
            tr(
              context,
              en: 'Add sample UTHM jobs',
              ms: 'Isi contoh job UTHM',
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
          if (kDebugMode) _sampleButton(),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              key: ValueKey(_attempt),
              stream: _postsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return StateMessage.error(
                    context: context,
                    title: tr(
                      context,
                      en: 'Could not load your job posts',
                      ms: 'Senarai iklan anda gagal dimuatkan',
                    ),
                    onRetry: _retry,
                  );
                }
                if (!snapshot.hasData) {
                  return const CardListSkeleton();
                }

                final docs =
                    snapshot.data!.docs.where((d) {
                      final status = d.data()['status'] as String? ?? 'draft';
                      return _statusFilter == 'all' || status == _statusFilter;
                    }).toList()..sort((a, b) {
                      final aUp =
                          (a.data()['updatedAt'] as Timestamp?)?.seconds ?? 0;
                      final bUp =
                          (b.data()['updatedAt'] as Timestamp?)?.seconds ?? 0;
                      return bUp.compareTo(aUp);
                    });

                if (docs.isEmpty) {
                  return StateMessage(
                    icon: Icons.post_add_outlined,
                    title: tr(
                      context,
                      en: 'No job posts in this filter yet',
                      ms: 'Belum ada iklan kerja dalam tapisan ini',
                    ),
                    message: tr(
                      context,
                      en: 'Create a draft first, then publish it when it is ready.',
                      ms: 'Cipta draf dahulu, kemudian terbitkan apabila sedia.',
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
                  itemBuilder: staggeredItems(tapScale: true, (context, index) {
                    final doc = docs[index];
                    final job = JobListing.fromFirestore(doc);
                    final cat = UthmCatalog.categoryById(job.categoryId);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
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
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.medium),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  IconTile(categoryIcon(job.categoryId)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          job.title.isEmpty
                                              ? tr(
                                                  context,
                                                  en: 'Untitled Draft',
                                                  ms: 'Draf Tanpa Tajuk',
                                                )
                                              : job.title,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        const SizedBox(height: 6),
                                        JobStatusPill(status: job.status),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    color: scheme.outline,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              InfoLine(
                                icon: Icons.place_outlined,
                                text: job.venue.isEmpty ? 'UTHM' : job.venue,
                              ),
                              const SizedBox(height: 6),
                              if (job.status == 'draft') ...[
                                if (cat != null)
                                  InfoLine(
                                    icon: Icons.category_outlined,
                                    text: cat.label(context),
                                  ),
                              ] else ...[
                                InfoLine(
                                  icon: Icons.schedule,
                                  text: friendlyMytShift(
                                    context,
                                    job.startsAt,
                                    job.endsAt,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                InfoLine(
                                  icon: Icons.people_outline,
                                  text:
                                      '${tr(context, en: 'Applicants', ms: 'Pemohon')}: ${job.applicantCount} · '
                                      '${tr(context, en: 'Accepted', ms: 'Diterima')}: ${job.acceptedCount}/${job.requiredCount}',
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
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
