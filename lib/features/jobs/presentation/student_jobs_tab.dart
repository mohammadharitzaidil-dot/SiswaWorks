import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../../timetable/domain/class_session.dart';
import '../domain/job_listing.dart';
import '../domain/job_matching_engine.dart';
import 'job_detail_screen.dart';

enum _StudentJobsSubTab { recommended, allJobs }

class StudentJobsTab extends StatefulWidget {
  const StudentJobsTab({
    super.key,
    required this.db,
    required this.uid,
    this.onNavigateToTimetable,
    this.onNavigateToProfile,
  });

  final FirebaseFirestore db;
  final String uid;
  final VoidCallback? onNavigateToTimetable;
  final VoidCallback? onNavigateToProfile;

  @override
  State<StudentJobsTab> createState() => _StudentJobsTabState();
}

class _StudentJobsTabState extends State<StudentJobsTab> {
  _StudentJobsSubTab _subTab = _StudentJobsSubTab.recommended;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategoryId;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final profileStream = widget.db
        .collection('users')
        .doc(widget.uid)
        .snapshots();
    final timetableMetaStream = widget.db
        .collection('timetables')
        .doc(widget.uid)
        .snapshots();
    final sessionsStream = widget.db
        .collection('timetables')
        .doc(widget.uid)
        .collection('class_sessions')
        .snapshots();
    final openJobsStream = widget.db
        .collection('jobs')
        .where('status', isEqualTo: 'open')
        .snapshots();
    final plansStream = widget.db
        .collection('organiser_plans')
        .where('tier', isEqualTo: 'premium')
        .snapshots();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: profileStream,
      builder: (context, profileSnap) {
        final profileData =
            profileSnap.data?.data() ?? const <String, dynamic>{};
        final studentSkillIds =
            (profileData['skillIds'] as Iterable?)
                ?.whereType<String>()
                .toSet() ??
            const <String>{};
        final preferredCategoryIds =
            (profileData['preferredCategoryIds'] as Iterable?)
                ?.whereType<String>()
                .toSet() ??
            const <String>{};

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: timetableMetaStream,
          builder: (context, metaSnap) {
            final timetableConfirmed =
                TimetableMeta.fromFirestore(metaSnap.data).confirmed;

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: sessionsStream,
              builder: (context, sessionSnap) {
                final classSessions =
                    sessionSnap.data?.docs
                        .map(ClassSession.fromFirestore)
                        .toList() ??
                    const <ClassSession>[];

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: plansStream,
                  builder: (context, planSnap) {
                    final now = DateTime.now();
                    final activePremiumUids = <String>{};
                    if (planSnap.hasData) {
                      for (final doc in planSnap.data!.docs) {
                        final d = doc.data();
                        final expiresAt =
                            (d['expiresAt'] as Timestamp?)?.toDate();
                        if (expiresAt != null && expiresAt.isAfter(now)) {
                          activePremiumUids.add(doc.id);
                        }
                      }
                    }

                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: openJobsStream,
                      builder: (context, jobsSnap) {
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.medium,
                                AppSpacing.small,
                                AppSpacing.medium,
                                0,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SegmentedButton<_StudentJobsSubTab>(
                                    segments: [
                                      ButtonSegment(
                                        value: _StudentJobsSubTab.recommended,
                                        icon: const Icon(
                                          Icons.auto_awesome_outlined,
                                        ),
                                        label: Text(
                                          tr(
                                            context,
                                            en: 'Recommended',
                                            ms: 'Disyorkan',
                                          ),
                                        ),
                                      ),
                                      ButtonSegment(
                                        value: _StudentJobsSubTab.allJobs,
                                        icon: const Icon(Icons.list_alt),
                                        label: Text(
                                          tr(
                                            context,
                                            en: 'All Jobs',
                                            ms: 'Semua Kerja',
                                          ),
                                        ),
                                      ),
                                    ],
                                    selected: {_subTab},
                                    onSelectionChanged: (selection) => setState(
                                      () => _subTab = selection.first,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.small),
                                  TextField(
                                    controller: _searchController,
                                    onChanged: (v) =>
                                        setState(() => _searchQuery = v),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      prefixIcon: const Icon(Icons.search),
                                      hintText: tr(
                                        context,
                                        en: 'Search title, venue, or organiser…',
                                        ms: 'Cari tajuk, lokasi, atau penganjur…',
                                      ),
                                      suffixIcon: _searchQuery.isEmpty
                                          ? null
                                          : IconButton(
                                              icon: const Icon(Icons.clear),
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(
                                                  () => _searchQuery = '',
                                                );
                                              },
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.small),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 8,
                                          ),
                                          child: FilterChip(
                                            label: Text(
                                              tr(
                                                context,
                                                en: 'All Categories',
                                                ms: 'Semua Kategori',
                                              ),
                                            ),
                                            selected:
                                                _selectedCategoryId == null,
                                            onSelected: (_) => setState(
                                              () => _selectedCategoryId = null,
                                            ),
                                          ),
                                        ),
                                        for (final cat
                                            in UthmCatalog.categories)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              right: 8,
                                            ),
                                            child: FilterChip(
                                              label: Text(cat.label(context)),
                                              selected:
                                                  _selectedCategoryId == cat.id,
                                              onSelected: (selected) =>
                                                  setState(
                                                    () => _selectedCategoryId =
                                                        selected
                                                        ? cat.id
                                                        : null,
                                                  ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.small),
                            Expanded(
                              child: _buildJobsList(
                                context: context,
                                scheme: scheme,
                                jobsSnap: jobsSnap,
                                now: now,
                                timetableConfirmed: timetableConfirmed,
                                classSessions: classSessions,
                                studentSkillIds: studentSkillIds,
                                preferredCategoryIds: preferredCategoryIds,
                                activePremiumUids: activePremiumUids,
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
      },
    );
  }

  Widget _buildJobsList({
    required BuildContext context,
    required ColorScheme scheme,
    required AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> jobsSnap,
    required DateTime now,
    required bool timetableConfirmed,
    required List<ClassSession> classSessions,
    required Set<String> studentSkillIds,
    required Set<String> preferredCategoryIds,
    required Set<String> activePremiumUids,
  }) {
    if (jobsSnap.hasError) {
      return Center(
        child: Text(
          tr(
            context,
            en: 'Could not load jobs.',
            ms: 'Gagal memuatkan senarai kerja.',
          ),
        ),
      );
    }
    if (!jobsSnap.hasData) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_subTab == _StudentJobsSubTab.recommended && !timetableConfirmed) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Card(
            elevation: 0,
            color: scheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.medium),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 40,
                    color: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    tr(
                      context,
                      en: 'Confirm Your Timetable First',
                      ms: 'Sahkan Jadual Kuliah Anda Dahulu',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    tr(
                      context,
                      en: 'Recommended shows only shifts with zero MYT class clashes and matching skills. Confirm your weekly timetable (even if you have 0 classes), or switch to All Jobs.',
                      ms: 'Tab Disyorkan hanya memaparkan kerja tanpa pertembungan jadual MYT dan sepadan kemahiran. Sahkan jadual mingguan anda (termasuk jika 0 kuliah), atau buka Semua Kerja.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (widget.onNavigateToTimetable != null)
                        FilledButton.icon(
                          onPressed: widget.onNavigateToTimetable,
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            tr(
                              context,
                              en: 'Open Timetable',
                              ms: 'Buka Jadual',
                            ),
                          ),
                        ),
                      OutlinedButton(
                        onPressed: () => setState(
                          () => _subTab = _StudentJobsSubTab.allJobs,
                        ),
                        child: Text(
                          tr(
                            context,
                            en: 'Browse All Jobs',
                            ms: 'Lihat Semua Kerja',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final openIntakeJobs = jobsSnap.data!.docs
        .map(JobListing.fromFirestore)
        .where((job) => job.isOpenForIntake(now))
        .toList();

    final evaluations = _subTab == _StudentJobsSubTab.recommended
        ? JobMatchingEngine.buildRecommended(
            openJobs: openIntakeJobs,
            timetableConfirmed: timetableConfirmed,
            classSessions: classSessions,
            studentSkillIds: studentSkillIds,
            preferredCategoryIds: preferredCategoryIds,
            activePremiumOrgUids: activePremiumUids,
            searchQuery: _searchQuery,
            categoryFilterId: _selectedCategoryId,
          )
        : JobMatchingEngine.evaluateAll(
            openJobs: openIntakeJobs,
            timetableConfirmed: timetableConfirmed,
            classSessions: classSessions,
            studentSkillIds: studentSkillIds,
            preferredCategoryIds: preferredCategoryIds,
            activePremiumOrgUids: activePremiumUids,
            searchQuery: _searchQuery,
            categoryFilterId: _selectedCategoryId,
          );

    if (evaluations.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.work_off_outlined,
                size: 48,
                color: scheme.outline,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                _subTab == _StudentJobsSubTab.recommended
                    ? tr(
                        context,
                        en: 'No conflict-free matching jobs right now',
                        ms: 'Tiada kerja sepadan tanpa pertembungan buat masa ini',
                      )
                    : tr(
                        context,
                        en: 'No open jobs match your filter',
                        ms: 'Tiada iklan terbuka sepadan tapisan anda',
                      ),
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (_subTab == _StudentJobsSubTab.recommended) ...[
                const SizedBox(height: AppSpacing.small),
                Text(
                  tr(
                    context,
                    en: 'Update your skills in Profile or check All Jobs to see shifts with clash/skill badges.',
                    ms: 'Kemas kini kemahiran dalam Profil atau semak Semua Kerja untuk melihat semua iklan terbuka.',
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.medium),
                Wrap(
                  spacing: 8,
                  children: [
                    if (widget.onNavigateToProfile != null)
                      OutlinedButton(
                        onPressed: widget.onNavigateToProfile,
                        child: Text(
                          tr(
                            context,
                            en: 'Edit My Skills',
                            ms: 'Sunting Kemahiran',
                          ),
                        ),
                      ),
                    FilledButton.tonal(
                      onPressed: () =>
                          setState(() => _subTab = _StudentJobsSubTab.allJobs),
                      child: Text(
                        tr(context, en: 'See All Jobs', ms: 'Lihat Semua Kerja'),
                      ),
                    ),
                  ],
                ),
              ],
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
      itemCount: evaluations.length,
      itemBuilder: (context, index) {
        final evaluation = evaluations[index];
        return _StudentJobCard(
          evaluation: evaluation,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => JobDetailScreen(
                db: widget.db,
                jobId: evaluation.job.id,
                initialJob: evaluation.job,
                uid: widget.uid,
                isOrganization: false,
                evaluation: evaluation,
                studentSkillIds: studentSkillIds,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StudentJobCard extends StatelessWidget {
  const _StudentJobCard({
    required this.evaluation,
    required this.onTap,
  });

  final JobMatchEvaluation evaluation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final job = evaluation.job;
    final category = UthmCatalog.categoryById(job.categoryId);
    final payBasisLabel = job.payBasis == 'hour'
        ? tr(context, en: 'hr', ms: 'jam')
        : tr(context, en: 'shift', ms: 'syif');

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.small),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title.isEmpty
                              ? tr(context, en: 'Untitled Job', ms: 'Kerja Tanpa Tajuk')
                              : job.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if ((job.organizerName ?? '').isNotEmpty)
                          Text(
                            job.organizerName!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.primary),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'RM ${job.payAmountRm.toStringAsFixed(2)} / $payBasisLabel',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
              Row(
                children: [
                  Icon(Icons.place_outlined, size: 16, color: scheme.outline),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      job.venue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.schedule, size: 16, color: scheme.outline),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${formatMytDateTime(job.startsAt)} – ${formatMytDateTime(job.endsAt).split(' ').last} (MYT)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    '${job.acceptedCount}/${job.requiredCount} ${tr(context, en: 'filled', ms: 'diisi')}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (evaluation.isOrganiserPremium)
                    _StatusBadge(
                      icon: Icons.workspace_premium,
                      label: tr(
                        context,
                        en: 'Featured Organiser',
                        ms: 'Penganjur Pilihan',
                      ),
                      background: Colors.amber.shade100,
                      foreground: Colors.brown.shade900,
                    ),
                  if (category != null)
                    _StatusBadge(
                      icon: Icons.category_outlined,
                      label: category.label(context),
                      background: scheme.surfaceContainerHighest,
                      foreground: scheme.onSurfaceVariant,
                    ),
                  if (evaluation.isEligibleForRecommended)
                    _StatusBadge(
                      icon: Icons.check_circle_outline,
                      label: tr(
                        context,
                        en: 'Conflict-Free Match',
                        ms: 'Sepadan & Tiada Pertembungan',
                      ),
                      background: Colors.green.shade100,
                      foreground: Colors.green.shade900,
                    ),
                  if (!evaluation.timetableConfirmed)
                    _StatusBadge(
                      icon: Icons.help_outline,
                      label: tr(
                        context,
                        en: 'Timetable Unconfirmed',
                        ms: 'Jadual Belum Sah',
                      ),
                      background: scheme.secondaryContainer,
                      foreground: scheme.onSecondaryContainer,
                    ),
                  if (evaluation.hasClassClash)
                    _StatusBadge(
                      icon: Icons.warning_amber_rounded,
                      label: tr(
                        context,
                        en: 'Class Clash (${evaluation.clashingSessions.first.courseCode})',
                        ms: 'Bertembung Kuliah (${evaluation.clashingSessions.first.courseCode})',
                      ),
                      background: scheme.errorContainer,
                      foreground: scheme.onErrorContainer,
                    ),
                  if (evaluation.hasMissingSkills)
                    _StatusBadge(
                      icon: Icons.build_circle_outlined,
                      label: tr(
                        context,
                        en: 'Missing ${evaluation.missingSkillIds.length} Skill(s)',
                        ms: 'Kurang ${evaluation.missingSkillIds.length} Kemahiran',
                      ),
                      background: Colors.orange.shade100,
                      foreground: Colors.deepOrange.shade900,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: foreground),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
