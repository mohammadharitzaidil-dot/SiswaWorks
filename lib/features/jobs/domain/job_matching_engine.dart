import '../../../core/l10n/bilingual.dart';
import '../../timetable/domain/class_session.dart';
import 'job_listing.dart';

class JobMatchEvaluation {
  const JobMatchEvaluation({
    required this.job,
    required this.timetableConfirmed,
    required this.clashingSessions,
    required this.missingSkillIds,
    required this.matchesPreferredCategory,
    required this.isOrganiserPremium,
  });

  final JobListing job;
  final bool timetableConfirmed;
  final List<ClassSession> clashingSessions;
  final List<String> missingSkillIds;
  final bool matchesPreferredCategory;
  final bool isOrganiserPremium;

  bool get hasClassClash => clashingSessions.isNotEmpty;
  bool get hasMissingSkills => missingSkillIds.isNotEmpty;

  /// True only when student confirmed timetable, has zero MYT class clashes,
  /// and satisfies every required skill on the job.
  bool get isEligibleForRecommended =>
      timetableConfirmed && !hasClassClash && !hasMissingSkills;

  /// True when applying should show the Warning Confirmation Popup.
  bool get requiresApplyWarning => !isEligibleForRecommended;
}

/// Pure-Dart Student Job Matching Engine operating strictly in MYT (UTC+8).
abstract final class JobMatchingEngine {
  /// Evaluates a single [job] against the student's timetable and skill/category profile.
  static JobMatchEvaluation evaluate({
    required JobListing job,
    required bool timetableConfirmed,
    required List<ClassSession> classSessions,
    required Set<String> studentSkillIds,
    required Set<String> preferredCategoryIds,
    Set<String> activePremiumOrgUids = const {},
  }) {
    final clashes = <ClassSession>[];
    if (job.startsAt != null && job.endsAt != null) {
      final startMyt = toMyt(job.startsAt!);
      final endMyt = toMyt(job.endsAt!);
      // Compare against every MYT calendar date covered by the shift.
      var cursorDay = DateTime.utc(
        startMyt.year,
        startMyt.month,
        startMyt.day,
      );
      final lastDay = DateTime.utc(endMyt.year, endMyt.month, endMyt.day);

      while (!cursorDay.isAfter(lastDay)) {
        final weekday = cursorDay.weekday;
        for (final session in classSessions) {
          if (session.dayOfWeek != weekday) continue;
          final classStart = cursorDay.add(
            Duration(minutes: session.startMinute),
          );
          final classEnd = cursorDay.add(
            Duration(minutes: session.endMinute),
          );
          // Exact half-open interval overlap: jobStart < classEnd && classStart < jobEnd
          if (startMyt.isBefore(classEnd) && classStart.isBefore(endMyt)) {
            if (!clashes.any((existing) => existing.id == session.id)) {
              clashes.add(session);
            }
          }
        }
        cursorDay = cursorDay.add(const Duration(days: 1));
      }
    }

    final missingSkills = [
      for (final req in job.requiredSkillIds)
        if (!studentSkillIds.contains(req)) req,
    ];

    final isPremium =
        job.isPremiumSnapshot ||
        activePremiumOrgUids.contains(job.ownerOrgUid);

    final matchesPreferred =
        job.categoryId != null &&
        preferredCategoryIds.contains(job.categoryId);

    return JobMatchEvaluation(
      job: job,
      timetableConfirmed: timetableConfirmed,
      clashingSessions: clashes,
      missingSkillIds: missingSkills,
      matchesPreferredCategory: matchesPreferred,
      isOrganiserPremium: isPremium,
    );
  }

  /// Evaluates open jobs, optionally filtering by search text and category,
  /// and sorts eligible jobs for **Recommended** (Premium organisers first,
  /// then preferred categories, then earliest start time).
  static List<JobMatchEvaluation> buildRecommended({
    required Iterable<JobListing> openJobs,
    required bool timetableConfirmed,
    required List<ClassSession> classSessions,
    required Set<String> studentSkillIds,
    required Set<String> preferredCategoryIds,
    Set<String> activePremiumOrgUids = const {},
    String searchQuery = '',
    String? categoryFilterId,
  }) {
    if (!timetableConfirmed) return const [];
    final evaluated = evaluateAll(
      openJobs: openJobs,
      timetableConfirmed: timetableConfirmed,
      classSessions: classSessions,
      studentSkillIds: studentSkillIds,
      preferredCategoryIds: preferredCategoryIds,
      activePremiumOrgUids: activePremiumOrgUids,
      searchQuery: searchQuery,
      categoryFilterId: categoryFilterId,
    ).where((e) => e.isEligibleForRecommended).toList();

    evaluated.sort((a, b) {
      if (a.isOrganiserPremium != b.isOrganiserPremium) {
        return a.isOrganiserPremium ? -1 : 1;
      }
      if (a.matchesPreferredCategory != b.matchesPreferredCategory) {
        return a.matchesPreferredCategory ? -1 : 1;
      }
      final aStart = a.job.startsAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bStart = b.job.startsAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return aStart.compareTo(bStart);
    });
    return evaluated;
  }

  /// Evaluates all open jobs with search & category filtering for the **All Jobs** tab.
  static List<JobMatchEvaluation> evaluateAll({
    required Iterable<JobListing> openJobs,
    required bool timetableConfirmed,
    required List<ClassSession> classSessions,
    required Set<String> studentSkillIds,
    required Set<String> preferredCategoryIds,
    Set<String> activePremiumOrgUids = const {},
    String searchQuery = '',
    String? categoryFilterId,
  }) {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final matches = <JobMatchEvaluation>[];

    for (final job in openJobs) {
      if (categoryFilterId != null &&
          categoryFilterId.isNotEmpty &&
          job.categoryId != categoryFilterId) {
        continue;
      }
      if (normalizedQuery.isNotEmpty) {
        final haystack =
            '${job.title} ${job.description} ${job.venue} ${job.organizerName ?? ''}'
                .toLowerCase();
        if (!haystack.contains(normalizedQuery)) continue;
      }
      matches.add(
        evaluate(
          job: job,
          timetableConfirmed: timetableConfirmed,
          classSessions: classSessions,
          studentSkillIds: studentSkillIds,
          preferredCategoryIds: preferredCategoryIds,
          activePremiumOrgUids: activePremiumOrgUids,
        ),
      );
    }

    matches.sort((a, b) {
      final aStart = a.job.startsAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bStart = b.job.startsAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return aStart.compareTo(bStart);
    });
    return matches;
  }
}
