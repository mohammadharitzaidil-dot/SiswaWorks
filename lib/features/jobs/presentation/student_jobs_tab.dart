import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../timetable/domain/class_session.dart';
import '../domain/job_listing.dart';
import '../domain/job_matching_engine.dart';
import 'job_detail_screen.dart';

enum _StudentJobsSubTab { recommended, allJobs }

typedef _Doc = DocumentSnapshot<Map<String, dynamic>>;
typedef _Docs = QuerySnapshot<Map<String, dynamic>>;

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

  // Subscribed once, not per build: rebuilding on every keystroke must not
  // reopen five Firestore listeners.
  int _attempt = 0;
  late Stream<_Doc> _profileStream;
  late Stream<_Doc> _timetableMetaStream;
  late Stream<_Docs> _sessionsStream;
  late Stream<_Docs> _plansStream;
  late Stream<_Docs> _openJobsStream;

  void _subscribe() {
    final timetable = widget.db.collection('timetables').doc(widget.uid);
    _profileStream = widget.db.collection('users').doc(widget.uid).snapshots();
    _timetableMetaStream = timetable.snapshots();
    _sessionsStream = timetable.collection('class_sessions').snapshots();
    _plansStream = widget.db
        .collection('organiser_plans')
        .where('tier', isEqualTo: 'premium')
        .snapshots();
    _openJobsStream = widget.db
        .collection('jobs')
        .where('status', isEqualTo: 'open')
        .snapshots();
  }

  void _retry() => setState(() {
    _attempt++;
    _subscribe();
  });

  @override
  void initState() {
    super.initState();
    _subscribe();
    _clockTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  static Set<String> _stringSet(Object? value) =>
      (value as Iterable?)?.whereType<String>().toSet() ?? const <String>{};

  @override
  Widget build(BuildContext context) => StreamBuilder<_Doc>(
    key: ValueKey(_attempt),
    stream: _profileStream,
    builder: (context, profileSnap) => StreamBuilder<_Doc>(
      stream: _timetableMetaStream,
      builder: (context, metaSnap) => StreamBuilder<_Docs>(
        stream: _sessionsStream,
        builder: (context, sessionSnap) => StreamBuilder<_Docs>(
          stream: _plansStream,
          builder: (context, planSnap) => StreamBuilder<_Docs>(
            stream: _openJobsStream,
            builder: (context, jobsSnap) {
              final required = <AsyncSnapshot<Object>>[
                profileSnap,
                metaSnap,
                sessionSnap,
                jobsSnap,
              ];
              final profile =
                  profileSnap.data?.data() ?? const <String, dynamic>{};
              final now = DateTime.now();
              return _buildPage(
                context,
                failed: required.any((s) => s.hasError),
                // Premium plans only affect ordering, so their failure must not
                // hide jobs; waiting for them avoids a visible re-sort.
                loading:
                    required.any((s) => !s.hasData) ||
                    (!planSnap.hasData && !planSnap.hasError),
                now: now,
                displayName: (profile['displayName'] as String? ?? '').trim(),
                jobs: [
                  for (final doc in jobsSnap.data?.docs ?? const [])
                    JobListing.fromFirestore(doc),
                ],
                timetableConfirmed: TimetableMeta.fromFirestore(metaSnap.data)
                    .confirmed,
                classSessions: [
                  for (final doc in sessionSnap.data?.docs ?? const [])
                    ClassSession.fromFirestore(doc),
                ],
                studentSkillIds: _stringSet(profile['skillIds']),
                preferredCategoryIds: _stringSet(
                  profile['preferredCategoryIds'],
                ),
                activePremiumUids: {
                  for (final doc in planSnap.data?.docs ?? const [])
                    if ((doc.data()['expiresAt'] as Timestamp?)
                            ?.toDate()
                            .isAfter(now) ??
                        false)
                      doc.id,
                },
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _buildPage(
    BuildContext context, {
    required bool failed,
    required bool loading,
    required DateTime now,
    required String displayName,
    required List<JobListing> jobs,
    required bool timetableConfirmed,
    required List<ClassSession> classSessions,
    required Set<String> studentSkillIds,
    required Set<String> preferredCategoryIds,
    required Set<String> activePremiumUids,
  }) {
    if (failed) {
      return StateMessage.error(
        context: context,
        title: tr(
          context,
          en: 'Could not load jobs',
          ms: 'Gagal memuatkan senarai kerja',
        ),
        onRetry: _retry,
      );
    }

    final recommended = _subTab == _StudentJobsSubTab.recommended;
    final needsTimetable = recommended && !timetableConfirmed;
    final openJobs = jobs.where((job) => job.isOpenForIntake(now)).toList();
    final evaluations = loading || needsTimetable
        ? const <JobMatchEvaluation>[]
        : recommended
        ? JobMatchingEngine.buildRecommended(
            openJobs: openJobs,
            timetableConfirmed: timetableConfirmed,
            classSessions: classSessions,
            studentSkillIds: studentSkillIds,
            preferredCategoryIds: preferredCategoryIds,
            activePremiumOrgUids: activePremiumUids,
            searchQuery: _searchQuery,
            categoryFilterId: _selectedCategoryId,
          )
        : JobMatchingEngine.evaluateAll(
            openJobs: openJobs,
            timetableConfirmed: timetableConfirmed,
            classSessions: classSessions,
            studentSkillIds: studentSkillIds,
            preferredCategoryIds: preferredCategoryIds,
            activePremiumOrgUids: activePremiumUids,
            searchQuery: _searchQuery,
            categoryFilterId: _selectedCategoryId,
          );

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: _buildHeader(context, displayName)),
        if (loading)
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            sliver: SliverToBoxAdapter(child: JobCardsSkeleton()),
          )
        else if (needsTimetable || evaluations.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: needsTimetable
                ? _buildTimetablePrompt(context)
                : _buildEmpty(context, recommended: recommended),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium,
              0,
              AppSpacing.medium,
              10,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                recommended
                    ? tr(
                        context,
                        en: '${evaluations.length} job(s) fit your timetable and skills',
                        ms: '${evaluations.length} kerja sesuai dengan jadual dan kemahiran anda',
                      )
                    : tr(
                        context,
                        en: '${evaluations.length} open job(s)',
                        ms: '${evaluations.length} kerja dibuka',
                      ),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium,
              0,
              AppSpacing.medium,
              AppSpacing.large,
            ),
            sliver: SliverList.builder(
              itemCount: evaluations.length,
              itemBuilder: (context, index) {
                final evaluation = evaluations[index];
                return EntranceAnimation(
                  key: ValueKey('${_subTab.name}-${evaluation.job.id}'),
                  index: index,
                  child: TapScale(
                    child: _StudentJobCard(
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
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHeader(BuildContext context, String displayName) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
              EntranceAnimation(
                child: GradientBanner(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName.isEmpty
                                  ? tr(context, en: 'Hello!', ms: 'Hai!')
                                  : tr(
                                      context,
                                      en: 'Hello, $displayName',
                                      ms: 'Hai, $displayName',
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr(
                                context,
                                en: 'Find a shift that fits around your classes.',
                                ms: 'Cari syif yang kena dengan jadual kuliah anda.',
                              ),
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.rocket_launch_outlined,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (v) => setState(() => _searchQuery = v),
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
                          tooltip: tr(
                            context,
                            en: 'Clear search',
                            ms: 'Kosongkan carian',
                          ),
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<_StudentJobsSubTab>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: _StudentJobsSubTab.recommended,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: Text(
                      tr(context, en: 'Recommended', ms: 'Disyorkan'),
                    ),
                  ),
                  ButtonSegment(
                    value: _StudentJobsSubTab.allJobs,
                    icon: const Icon(Icons.list_alt),
                    label: Text(tr(context, en: 'All Jobs', ms: 'Semua Kerja')),
                  ),
                ],
                selected: {_subTab},
                onSelectionChanged: (selection) =>
                    setState(() => _subTab = selection.first),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: 10,
          ),
          child: Row(
            spacing: 8,
            children: [
              FilterChip(
                label: Text(
                  tr(context, en: 'All Categories', ms: 'Semua Kategori'),
                ),
                selected: _selectedCategoryId == null,
                onSelected: (_) => setState(() => _selectedCategoryId = null),
              ),
              for (final cat in UthmCatalog.categories)
                FilterChip(
                  avatar: Icon(categoryIcon(cat.id), color: scheme.primary),
                  label: Text(cat.label(context)),
                  selected: _selectedCategoryId == cat.id,
                  onSelected: (selected) => setState(
                    () => _selectedCategoryId = selected ? cat.id : null,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimetablePrompt(BuildContext context) => StateMessage(
    icon: Icons.calendar_month_outlined,
    title: tr(
      context,
      en: 'Confirm Your Timetable First',
      ms: 'Sahkan Jadual Kuliah Anda Dahulu',
    ),
    message: tr(
      context,
      en: 'Recommended only shows shifts that do not clash with your classes and match your skills. Confirm your weekly timetable, even if you have no classes.',
      ms: 'Disyorkan hanya memaparkan syif yang tidak bertembung dengan kuliah dan sepadan dengan kemahiran anda. Sahkan jadual mingguan anda, walaupun tiada kuliah.',
    ),
    actions: [
      if (widget.onNavigateToTimetable != null)
        FilledButton.icon(
          onPressed: widget.onNavigateToTimetable,
          icon: const Icon(Icons.calendar_today),
          label: Text(tr(context, en: 'Open Timetable', ms: 'Buka Jadual')),
        ),
      OutlinedButton(
        onPressed: () => setState(() => _subTab = _StudentJobsSubTab.allJobs),
        child: Text(
          tr(context, en: 'Browse All Jobs', ms: 'Lihat Semua Kerja'),
        ),
      ),
    ],
  );

  Widget _buildEmpty(BuildContext context, {required bool recommended}) {
    final filtered =
        _searchQuery.trim().isNotEmpty || _selectedCategoryId != null;
    return StateMessage(
      icon: filtered ? Icons.search_off : Icons.work_off_outlined,
      title: filtered
          ? tr(
              context,
              en: 'No jobs match your search',
              ms: 'Tiada kerja sepadan dengan carian anda',
            )
          : recommended
          ? tr(
              context,
              en: 'No conflict-free matching jobs right now',
              ms: 'Tiada kerja sepadan tanpa pertembungan buat masa ini',
            )
          : tr(
              context,
              en: 'No open jobs right now',
              ms: 'Tiada kerja dibuka buat masa ini',
            ),
      message: recommended && !filtered
          ? tr(
              context,
              en: 'Update your skills in Profile, or check All Jobs to see every open shift.',
              ms: 'Kemas kini kemahiran dalam Profil, atau semak Semua Kerja untuk melihat semua syif terbuka.',
            )
          : null,
      actions: [
        if (filtered)
          FilledButton.tonal(
            onPressed: () {
              _searchController.clear();
              setState(() {
                _searchQuery = '';
                _selectedCategoryId = null;
              });
            },
            child: Text(
              tr(context, en: 'Clear filters', ms: 'Kosongkan tapisan'),
            ),
          ),
        if (recommended && !filtered && widget.onNavigateToProfile != null)
          OutlinedButton(
            onPressed: widget.onNavigateToProfile,
            child: Text(
              tr(context, en: 'Edit My Skills', ms: 'Sunting Kemahiran'),
            ),
          ),
        if (recommended)
          FilledButton.tonal(
            onPressed: () =>
                setState(() => _subTab = _StudentJobsSubTab.allJobs),
            child: Text(
              tr(context, en: 'See All Jobs', ms: 'Lihat Semua Kerja'),
            ),
          ),
      ],
    );
  }
}

class _StudentJobCard extends StatelessWidget {
  const _StudentJobCard({required this.evaluation, required this.onTap});

  final JobMatchEvaluation evaluation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final job = evaluation.job;
    final category = UthmCatalog.categoryById(job.categoryId);
    final placesLeft = job.requiredCount - job.acceptedCount;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(
                    categoryIcon(job.categoryId),
                    tone: evaluation.isOrganiserPremium
                        ? Tone.premium
                        : Tone.info,
                  ),
                  const SizedBox(width: 12),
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
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                        if ((job.organizerName ?? '').isNotEmpty)
                          Text(
                            job.organizerName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              InfoLine(
                icon: Icons.schedule,
                text: friendlyMytShift(context, job.startsAt, job.endsAt),
              ),
              const SizedBox(height: 6),
              InfoLine(icon: Icons.place_outlined, text: job.venue),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (evaluation.isEligibleForRecommended)
                    StatusPill(
                      icon: Icons.check_circle_outline,
                      label: tr(
                        context,
                        en: 'Conflict-Free Match',
                        ms: 'Sepadan & Tiada Pertembungan',
                      ),
                      tone: Tone.success,
                    ),
                  if (!evaluation.timetableConfirmed)
                    StatusPill(
                      icon: Icons.help_outline,
                      label: tr(
                        context,
                        en: 'Timetable Unconfirmed',
                        ms: 'Jadual Belum Sah',
                      ),
                      tone: Tone.neutral,
                    ),
                  if (evaluation.hasClassClash)
                    StatusPill(
                      icon: Icons.warning_amber_rounded,
                      label: tr(
                        context,
                        en: 'Class Clash (${evaluation.clashingSessions.first.courseCode})',
                        ms: 'Bertembung Kuliah (${evaluation.clashingSessions.first.courseCode})',
                      ),
                      tone: Tone.danger,
                    ),
                  if (evaluation.hasMissingSkills)
                    StatusPill(
                      icon: Icons.build_circle_outlined,
                      label: tr(
                        context,
                        en: 'Missing ${evaluation.missingSkillIds.length} Skill(s)',
                        ms: 'Kurang ${evaluation.missingSkillIds.length} Kemahiran',
                      ),
                      tone: Tone.warning,
                    ),
                  if (evaluation.isOrganiserPremium)
                    StatusPill(
                      icon: Icons.workspace_premium,
                      label: tr(
                        context,
                        en: 'Featured Organiser',
                        ms: 'Penganjur Pilihan',
                      ),
                      tone: Tone.premium,
                    ),
                  if (category != null)
                    StatusPill(
                      label: category.label(context),
                      tone: Tone.neutral,
                    ),
                ],
              ),
              const Divider(),
              Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: 'RM ${job.payAmountRm.toStringAsFixed(2)}',
                        style: textTheme.titleMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                        children: [
                          TextSpan(
                            text: job.payBasis == 'hour'
                                ? tr(context, en: ' / hour', ms: ' / jam')
                                : tr(context, en: ' / shift', ms: ' / syif'),
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(
                        context,
                        en: '$placesLeft of ${job.requiredCount} places left',
                        ms: 'Baki $placesLeft/${job.requiredCount} tempat',
                      ),
                      textAlign: TextAlign.end,
                      style: textTheme.labelMedium?.copyWith(
                        color: placesLeft <= 2
                            ? toneColors(context, Tone.warning).fg
                            : scheme.onSurfaceVariant,
                      ),
                    ),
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
