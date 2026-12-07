import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/l10n/bilingual.dart';
import '../../jobs/domain/job_listing.dart';
import '../../jobs/presentation/job_detail_screen.dart';
import '../../jobs/presentation/job_editor_screen.dart';

class OrganiserDashboardTab extends StatelessWidget {
  const OrganiserDashboardTab({
    super.key,
    required this.db,
    required this.uid,
    required this.approved,
    this.onNavigateToPosts,
    this.onNavigateToPremium,
  });

  final FirebaseFirestore db;
  final String uid;
  final bool approved;
  final VoidCallback? onNavigateToPosts;
  final VoidCallback? onNavigateToPremium;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final monthKey = currentMytMonthKey();

    final orgStream = db
        .collection('organization_requests')
        .doc(uid)
        .snapshots();
    final planStream = db.collection('organiser_plans').doc(uid).snapshots();
    final usageStream = db
        .collection('monthly_usage')
        .doc(uid)
        .collection('months')
        .doc(monthKey)
        .snapshots();
    final jobsStream = db
        .collection('jobs')
        .where('ownerOrgUid', isEqualTo: uid)
        .snapshots();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: orgStream,
      builder: (context, orgSnap) {
        final orgName =
            (orgSnap.data?.data()?['officialName'] as String? ?? '').trim();

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: planStream,
          builder: (context, planSnap) {
            final planData = planSnap.data?.data();
            final expiresAt = (planData?['expiresAt'] as Timestamp?)?.toDate();
            final isPremium =
                planData?['tier'] == 'premium' &&
                expiresAt != null &&
                expiresAt.isAfter(DateTime.now());
            final quotaLimit = isPremium ? 30 : 10;

            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: usageStream,
              builder: (context, usageSnap) {
                final usedCount =
                    (usageSnap.data?.data()?['count'] as num?)?.toInt() ?? 0;
                final progress = (usedCount / quotaLimit).clamp(0.0, 1.0);

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: jobsStream,
                  builder: (context, jobsSnap) {
                    final jobs =
                        jobsSnap.data?.docs
                            .map(JobListing.fromFirestore)
                            .toList() ??
                        const <JobListing>[];

                    final openCount = jobs
                        .where((j) => j.status == 'open')
                        .length;
                    final draftCount = jobs
                        .where((j) => j.status == 'draft')
                        .length;
                    final closedCount = jobs
                        .where((j) => j.status == 'closed')
                        .length;
                    final totalApplicants = jobs.fold<int>(
                      0,
                      (acc, j) => acc + j.applicantCount,
                    );
                    final totalAccepted = jobs.fold<int>(
                      0,
                      (acc, j) => acc + j.acceptedCount,
                    );

                    final recentOpen =
                        jobs.where((j) => j.status == 'open').toList()..sort(
                          (a, b) =>
                              (b.publishedAt ??
                                      DateTime.fromMillisecondsSinceEpoch(0))
                                  .compareTo(
                                    a.publishedAt ??
                                        DateTime.fromMillisecondsSinceEpoch(0),
                                  ),
                        );

                    return ListView(
                      padding: const EdgeInsets.all(AppSpacing.medium),
                      children: [
                        Text(
                          orgName.isEmpty
                              ? tr(
                                  context,
                                  en: 'Organiser Workspace',
                                  ms: 'Ruang Kerja Penganjur',
                                )
                              : orgName,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(
                            context,
                            en: 'Verified UTHM Campus Organiser · $monthKey Monthly Overview',
                            ms: 'Penganjur Kampus UTHM Disahkan · Ringkasan Bulanan $monthKey',
                          ),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        Card(
                          elevation: 0,
                          color: isPremium
                              ? Colors.amber.shade100
                              : scheme.primaryContainer,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.medium),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      isPremium
                                          ? Icons.workspace_premium
                                          : Icons.analytics_outlined,
                                      color: isPremium
                                          ? Colors.brown.shade900
                                          : scheme.onPrimaryContainer,
                                    ),
                                    const SizedBox(width: AppSpacing.small),
                                    Expanded(
                                      child: Text(
                                        isPremium
                                            ? tr(
                                                context,
                                                en: 'Demo Premium Plan Active (30 Posts/Mo)',
                                                ms: 'Pelan Premium Demo Aktif (30 Iklan/Bln)',
                                              )
                                            : tr(
                                                context,
                                                en: 'Free Organiser Plan (10 Posts/Mo)',
                                                ms: 'Pelan Penganjur Percuma (10 Iklan/Bln)',
                                              ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: isPremium
                                                  ? Colors.brown.shade900
                                                  : scheme.onPrimaryContainer,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (isPremium) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '${tr(context, en: 'Valid until', ms: 'Sah sehingga')}: ${formatMytDateTime(expiresAt)} (MYT)',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Colors.brown.shade900,
                                        ),
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.medium),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      tr(
                                        context,
                                        en: 'Published in $monthKey',
                                        ms: 'Diterbitkan pada $monthKey',
                                      ),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: isPremium
                                            ? Colors.brown.shade900
                                            : scheme.onPrimaryContainer,
                                      ),
                                    ),
                                    Text(
                                      '$usedCount / $quotaLimit',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: isPremium
                                                ? Colors.brown.shade900
                                                : scheme.onPrimaryContainer,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 10,
                                    backgroundColor: Colors.white54,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.medium),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => JobEditorScreen(
                                            db: db,
                                            uid: uid,
                                            approved: approved,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(Icons.add),
                                      label: Text(
                                        tr(
                                          context,
                                          en: 'New Job Draft',
                                          ms: 'Draf Kerja Baharu',
                                        ),
                                      ),
                                    ),
                                    if (!isPremium &&
                                        onNavigateToPremium != null)
                                      OutlinedButton.icon(
                                        onPressed: onNavigateToPremium,
                                        icon: const Icon(
                                          Icons.workspace_premium_outlined,
                                        ),
                                        label: Text(
                                          tr(
                                            context,
                                            en: 'Boost to 30/mo (Demo RM9.90)',
                                            ms: 'Naik Taraf 30/bln (Demo RM9.90)',
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        Row(
                          children: [
                            Expanded(
                              child: _MetricTile(
                                icon: Icons.campaign_outlined,
                                label: tr(
                                  context,
                                  en: 'Open Posts',
                                  ms: 'Iklan Terbuka',
                                ),
                                value: '$openCount',
                              ),
                            ),
                            const SizedBox(width: AppSpacing.small),
                            Expanded(
                              child: _MetricTile(
                                icon: Icons.edit_note_outlined,
                                label: tr(
                                  context,
                                  en: 'Saved Drafts',
                                  ms: 'Draf Disimpan',
                                ),
                                value: '$draftCount',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Row(
                          children: [
                            Expanded(
                              child: _MetricTile(
                                icon: Icons.people_outline,
                                label: tr(
                                  context,
                                  en: 'Total Applicants',
                                  ms: 'Jumlah Pemohon',
                                ),
                                value: '$totalApplicants',
                              ),
                            ),
                            const SizedBox(width: AppSpacing.small),
                            Expanded(
                              child: _MetricTile(
                                icon: Icons.how_to_reg_outlined,
                                label: tr(
                                  context,
                                  en: 'Accepted / Closed',
                                  ms: 'Diterima / Ditutup',
                                ),
                                value: '$totalAccepted / $closedCount',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.large),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr(
                                context,
                                en: 'Active Open Job Posts',
                                ms: 'Iklan Kerja Sedang Dibuka',
                              ),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (onNavigateToPosts != null)
                              TextButton(
                                onPressed: onNavigateToPosts,
                                child: Text(
                                  tr(
                                    context,
                                    en: 'Manage All',
                                    ms: 'Urus Semua',
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (recentOpen.isEmpty)
                          Card(
                            elevation: 0,
                            color: scheme.surfaceContainerLow,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.large),
                              child: Text(
                                tr(
                                  context,
                                  en: 'No active open posts yet. Create a draft and publish to reach UTHM students.',
                                  ms: 'Tiada iklan terbuka buat masa ini. Cipta draf dan terbitkan untuk pelajar UTHM.',
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        else
                          for (final job in recentOpen.take(4))
                            Card(
                              margin: const EdgeInsets.only(
                                bottom: AppSpacing.small,
                              ),
                              child: ListTile(
                                title: Text(
                                  job.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${job.venue} · ${tr(context, en: 'Applicants', ms: 'Pemohon')}: ${job.applicantCount} (${job.acceptedCount}/${job.requiredCount})',
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => JobDetailScreen(
                                      db: db,
                                      jobId: job.id,
                                      initialJob: job,
                                      uid: uid,
                                      isOrganization: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
