import 'package:flutter_test/flutter_test.dart';
import 'package:siswaworks/core/l10n/bilingual.dart';
import 'package:siswaworks/features/jobs/domain/job_listing.dart';
import 'package:siswaworks/features/jobs/domain/job_matching_engine.dart';
import 'package:siswaworks/features/timetable/domain/class_session.dart';

JobListing _sampleJob({
  required String id,
  String ownerOrgUid = 'org-1',
  required DateTime startsAt,
  required DateTime endsAt,
  List<String> requiredSkillIds = const [],
  String? categoryId = 'campus_event',
  bool isPremiumSnapshot = false,
}) => JobListing(
  id: id,
  ownerOrgUid: ownerOrgUid,
  status: 'open',
  title: 'Job $id',
  description: 'Campus event duty',
  venue: 'Dewan Sultan Ibrahim (DSI)',
  venueId: 'dsi',
  categoryId: categoryId,
  requiredSkillIds: requiredSkillIds,
  payAmountSen: 5000,
  payBasis: 'shift',
  currency: 'MYR',
  requiredCount: 3,
  applicantCount: 0,
  acceptedCount: 0,
  revision: 2,
  startsAt: startsAt,
  endsAt: endsAt,
  deadlineAt: startsAt.subtract(const Duration(hours: 2)),
  isPremiumSnapshot: isPremiumSnapshot,
);

void main() {
  // Monday 14 Dec 2026 in MYT
  final mondayMorningStart = fromMytComponents(2026, 12, 14, 9, 0);
  final mondayMorningEnd = fromMytComponents(2026, 12, 14, 11, 0);
  final mondayBackToBackStart = fromMytComponents(2026, 12, 14, 10, 0);
  final mondayBackToBackEnd = fromMytComponents(2026, 12, 14, 12, 0);

  const mondayClass8To10 = ClassSession(
    id: 'c1',
    courseCode: 'BIT34103',
    title: 'Mobile Application Development',
    dayOfWeek: DateTime.monday,
    startMinute: 8 * 60,
    endMinute: 10 * 60,
  );

  test('detects overlapping MYT class clash and requires warning', () {
    final eval = JobMatchingEngine.evaluate(
      job: _sampleJob(
        id: 'clash',
        startsAt: mondayMorningStart,
        endsAt: mondayMorningEnd,
      ),
      timetableConfirmed: true,
      classSessions: const [mondayClass8To10],
      studentSkillIds: const {},
      preferredCategoryIds: const {},
    );

    expect(eval.hasClassClash, isTrue);
    expect(eval.clashingSessions.single.courseCode, 'BIT34103');
    expect(eval.isEligibleForRecommended, isFalse);
    expect(eval.requiresApplyWarning, isTrue);
  });

  test('allows back-to-back shift starting right when class ends in MYT', () {
    final eval = JobMatchingEngine.evaluate(
      job: _sampleJob(
        id: 'adjacent',
        startsAt: mondayBackToBackStart,
        endsAt: mondayBackToBackEnd,
      ),
      timetableConfirmed: true,
      classSessions: const [mondayClass8To10],
      studentSkillIds: const {},
      preferredCategoryIds: const {},
    );

    expect(eval.hasClassClash, isFalse);
    expect(eval.isEligibleForRecommended, isTrue);
    expect(eval.requiresApplyWarning, isFalse);
  });

  JobMatchEvaluation evaluateMonday8To10(DateTime start, DateTime end) =>
      JobMatchingEngine.evaluate(
        job: _sampleJob(id: 'long', startsAt: start, endsAt: end),
        timetableConfirmed: true,
        classSessions: const [mondayClass8To10],
        studentSkillIds: const {},
        preferredCategoryIds: const {},
      );

  test('a job lasting months clashes only within its daily hours', () {
    expect(
      evaluateMonday8To10(
        fromMytComponents(2026, 12, 29, 14),
        fromMytComponents(2027, 2, 28, 18),
      ).hasClassClash,
      isFalse,
    );
    expect(
      evaluateMonday8To10(
        fromMytComponents(2026, 12, 29, 9),
        fromMytComponents(2027, 2, 28, 17),
      ).hasClassClash,
      isTrue,
    );
  });

  test('an overnight shift clashes with a class the next morning', () {
    expect(
      evaluateMonday8To10(
        fromMytComponents(2026, 12, 13, 22),
        fromMytComponents(2026, 12, 14, 9),
      ).hasClassClash,
      isTrue,
    );
  });

  test(
    'blocks Recommended when timetable is unconfirmed or skills missing',
    () {
      final job = _sampleJob(
        id: 'skilled',
        startsAt: mondayBackToBackStart,
        endsAt: mondayBackToBackEnd,
        requiredSkillIds: const ['photography', 'event_crew'],
      );

      final unconfirmed = JobMatchingEngine.buildRecommended(
        openJobs: [job],
        timetableConfirmed: false,
        classSessions: const [],
        studentSkillIds: const {'photography', 'event_crew'},
        preferredCategoryIds: const {},
      );
      expect(unconfirmed, isEmpty);

      final missingSkillEval = JobMatchingEngine.evaluate(
        job: job,
        timetableConfirmed: true,
        classSessions: const [],
        studentSkillIds: const {'event_crew'},
        preferredCategoryIds: const {},
      );
      expect(missingSkillEval.missingSkillIds, ['photography']);
      expect(missingSkillEval.isEligibleForRecommended, isFalse);
    },
  );

  test('sorts active Premium organiser jobs first in Recommended', () {
    final regularSoon = _sampleJob(
      id: 'regular-soon',
      ownerOrgUid: 'org-free',
      startsAt: fromMytComponents(2026, 12, 15, 9, 0),
      endsAt: fromMytComponents(2026, 12, 15, 12, 0),
    );
    final premiumLater = _sampleJob(
      id: 'premium-later',
      ownerOrgUid: 'org-premium',
      startsAt: fromMytComponents(2026, 12, 16, 14, 0),
      endsAt: fromMytComponents(2026, 12, 16, 17, 0),
    );

    final recommended = JobMatchingEngine.buildRecommended(
      openJobs: [regularSoon, premiumLater],
      timetableConfirmed: true,
      classSessions: const [],
      studentSkillIds: const {},
      preferredCategoryIds: const {},
      activePremiumOrgUids: const {'org-premium'},
    );

    expect(recommended.map((e) => e.job.id).toList(), [
      'premium-later',
      'regular-soon',
    ]);
  });
}
