import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../jobs/domain/job_listing.dart';
import '../../jobs/presentation/job_detail_screen.dart';
import '../../jobs/presentation/job_editor_screen.dart';

typedef _Doc = DocumentSnapshot<Map<String, dynamic>>;
typedef _Docs = QuerySnapshot<Map<String, dynamic>>;

class OrganiserDashboardTab extends StatefulWidget {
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
  State<OrganiserDashboardTab> createState() => _OrganiserDashboardTabState();
}

class _OrganiserDashboardTabState extends State<OrganiserDashboardTab> {
  int _attempt = 0;
  late String _monthKey;
  late Stream<_Doc> _orgStream;
  late Stream<_Doc> _planStream;
  late Stream<_Doc> _usageStream;
  late Stream<_Docs> _jobsStream;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final db = widget.db;
    final uid = widget.uid;
    _monthKey = currentMytMonthKey();
    _orgStream = db.collection('organization_requests').doc(uid).snapshots();
    _planStream = db.collection('organiser_plans').doc(uid).snapshots();
    _usageStream = db
        .collection('monthly_usage')
        .doc(uid)
        .collection('months')
        .doc(_monthKey)
        .snapshots();
    _jobsStream = db
        .collection('jobs')
        .where('ownerOrgUid', isEqualTo: uid)
        .snapshots();
  }

  void _retry() => setState(() {
    _attempt++;
    _subscribe();
  });

  @override
  Widget build(BuildContext context) {
    // The quota resets monthly; follow the calendar if the app stays open.
    if (_monthKey != currentMytMonthKey()) {
      _attempt++;
      _subscribe();
    }
    return StreamBuilder<_Doc>(
      key: ValueKey(_attempt),
      stream: _orgStream,
      builder: (context, orgSnap) => StreamBuilder<_Doc>(
        stream: _planStream,
        builder: (context, planSnap) => StreamBuilder<_Doc>(
          stream: _usageStream,
          builder: (context, usageSnap) => StreamBuilder<_Docs>(
            stream: _jobsStream,
            builder: (context, jobsSnap) {
              final all = <AsyncSnapshot<Object>>[
                orgSnap,
                planSnap,
                usageSnap,
                jobsSnap,
              ];
              if (all.any((s) => s.hasError)) {
                return StateMessage.error(
                  context: context,
                  title: tr(
                    context,
                    en: 'Could not load your dashboard',
                    ms: 'Papan pemuka gagal dimuatkan',
                  ),
                  onRetry: _retry,
                );
              }
              return SkeletonSwitcher(
                loading: all.any((s) => !s.hasData),
                skeleton: const DashboardSkeleton(),
                builder: (context) => _buildContent(
                  context,
                  orgName:
                      (orgSnap.data!.data()?['officialName'] as String? ?? '')
                          .trim(),
                  plan: planSnap.data!.data(),
                  usedCount:
                      (usageSnap.data!.data()?['count'] as num?)?.toInt() ?? 0,
                  jobs: jobsSnap.data!.docs
                      .map(JobListing.fromFirestore)
                      .toList(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required String orgName,
    required Map<String, dynamic>? plan,
    required int usedCount,
    required List<JobListing> jobs,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final expiresAt = (plan?['expiresAt'] as Timestamp?)?.toDate();
    final isPremium =
        plan?['tier'] == 'premium' &&
        expiresAt != null &&
        expiresAt.isAfter(DateTime.now());

    int count(String status) => jobs.where((j) => j.status == status).length;
    int sum(int Function(JobListing) value) =>
        jobs.fold(0, (total, job) => total + value(job));

    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    final recentOpen = jobs.where((j) => j.status == 'open').toList()
      ..sort(
        (a, b) => (b.publishedAt ?? epoch).compareTo(a.publishedAt ?? epoch),
      );

    final metrics = [
      _MetricTile(
        icon: Icons.campaign_outlined,
        label: tr(context, en: 'Open Posts', ms: 'Iklan Terbuka'),
        value: '${count('open')}',
      ),
      _MetricTile(
        icon: Icons.edit_note_outlined,
        label: tr(context, en: 'Saved Drafts', ms: 'Draf Disimpan'),
        value: '${count('draft')}',
      ),
      _MetricTile(
        icon: Icons.people_outline,
        label: tr(context, en: 'Total Applicants', ms: 'Jumlah Pemohon'),
        value: '${sum((j) => j.applicantCount)}',
      ),
      _MetricTile(
        icon: Icons.how_to_reg_outlined,
        label: tr(context, en: 'Accepted / Closed', ms: 'Diterima / Ditutup'),
        value: '${sum((j) => j.acceptedCount)} / ${count('closed')}',
      ),
    ];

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
          style: textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.verified, size: 18, color: scheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                tr(
                  context,
                  en: 'Verified UTHM Campus Organiser',
                  ms: 'Penganjur Kampus UTHM Disahkan',
                ),
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.medium),
        EntranceAnimation(
          child: _QuotaCard(
            isPremium: isPremium,
            expiresAt: expiresAt,
            usedCount: usedCount,
            quota: isPremium ? 30 : 10,
            monthKey: _monthKey,
            onNewDraft: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => JobEditorScreen(
                  db: widget.db,
                  uid: widget.uid,
                  approved: widget.approved,
                ),
              ),
            ),
            onUpgrade: isPremium ? null : widget.onNavigateToPremium,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < metrics.length; i += 2) ...[
          EntranceAnimation(
            index: 1 + i ~/ 2,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(child: metrics[i]),
                  Expanded(child: metrics[i + 1]),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                tr(
                  context,
                  en: 'Active Open Job Posts',
                  ms: 'Iklan Kerja Sedang Dibuka',
                ),
                style: textTheme.titleMedium,
              ),
            ),
            if (widget.onNavigateToPosts != null)
              TextButton(
                onPressed: widget.onNavigateToPosts,
                child: Text(tr(context, en: 'Manage All', ms: 'Urus Semua')),
              ),
          ],
        ),
        const SizedBox(height: 4),
        if (recentOpen.isEmpty)
          Card(
            child: StateMessage(
              icon: Icons.campaign_outlined,
              title: tr(
                context,
                en: 'No active open posts yet',
                ms: 'Tiada iklan terbuka buat masa ini',
              ),
              message: tr(
                context,
                en: 'Create a draft and publish it to reach UTHM students.',
                ms: 'Cipta draf dan terbitkan untuk pelajar UTHM.',
              ),
            ),
          )
        else
          for (final (index, job) in recentOpen.take(4).indexed)
            EntranceAnimation(
              index: 3 + index,
              child: TapScale(
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.medium,
                      vertical: 6,
                    ),
                    leading: IconTile(categoryIcon(job.categoryId)),
                    title: Text(
                      job.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${job.venue}\n'
                      '${tr(context, en: 'Applicants', ms: 'Pemohon')}: ${job.applicantCount} · '
                      '${tr(context, en: 'Accepted', ms: 'Diterima')}: ${job.acceptedCount}/${job.requiredCount}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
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
                ),
              ),
            ),
      ],
    );
  }
}

class _QuotaCard extends StatelessWidget {
  const _QuotaCard({
    required this.isPremium,
    required this.expiresAt,
    required this.usedCount,
    required this.quota,
    required this.monthKey,
    required this.onNewDraft,
    required this.onUpgrade,
  });

  final bool isPremium;
  final DateTime? expiresAt;
  final int usedCount;
  final int quota;
  final String monthKey;
  final VoidCallback onNewDraft;
  final VoidCallback? onUpgrade;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const onBrand = Colors.white;
    const muted = Color(0xFFE2DCFF);
    const gold = Color(0xFFFFD66B);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isPremium ? Icons.workspace_premium : Icons.analytics_outlined,
                color: isPremium ? gold : onBrand,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isPremium
                      ? tr(
                          context,
                          en: 'Demo Premium Plan',
                          ms: 'Pelan Premium Demo',
                        )
                      : tr(
                          context,
                          en: 'Free Organiser Plan',
                          ms: 'Pelan Penganjur Percuma',
                        ),
                  style: textTheme.titleMedium?.copyWith(color: onBrand),
                ),
              ),
            ],
          ),
          if (isPremium)
            Text(
              '${tr(context, en: 'Valid until', ms: 'Sah sehingga')} ${friendlyMytDate(context, expiresAt)}',
              style: textTheme.bodySmall?.copyWith(color: muted),
            ),
          const SizedBox(height: 18),
          Text.rich(
            TextSpan(
              text: '$usedCount',
              style: textTheme.displaySmall?.copyWith(
                color: onBrand,
                fontWeight: FontWeight.w800,
              ),
              children: [
                TextSpan(
                  text: tr(
                    context,
                    en: ' of $quota posts used in $monthKey',
                    ms: ' daripada $quota iklan digunakan pada $monthKey',
                  ),
                  style: textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (usedCount / quota).clamp(0.0, 1.0)),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 10,
              borderRadius: BorderRadius.circular(999),
              color: gold,
              backgroundColor: Colors.white24,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: onBrand,
              foregroundColor: AppTheme.brandDark,
            ),
            onPressed: onNewDraft,
            icon: const Icon(Icons.add),
            label: Text(
              tr(context, en: 'New Job Draft', ms: 'Draf Kerja Baharu'),
            ),
          ),
          if (onUpgrade != null) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: onBrand),
              onPressed: onUpgrade,
              icon: const Icon(Icons.workspace_premium_outlined, color: gold),
              label: Text(
                tr(
                  context,
                  en: 'Boost to 30/mo (Demo RM9.90)',
                  ms: 'Naik Taraf 30/bln (Demo RM9.90)',
                ),
              ),
            ),
          ],
        ],
      ),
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
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon, size: 36),
            const SizedBox(height: 12),
            Text(value, style: textTheme.headlineSmall),
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
