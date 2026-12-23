import 'package:flutter_test/flutter_test.dart';
import 'package:siswaworks/core/catalog/uthm_catalog.dart';
import 'package:siswaworks/features/jobs/data/sample_jobs.dart';

void main() {
  test('every sample is a labelled draft that meets the publish rules', () {
    expect(sampleJobs, hasLength(8));
    for (final job in sampleJobs) {
      expect(UthmCatalog.allowedVenueIds, contains(job.venueId));
      expect(UthmCatalog.allowedCategoryIds, contains(job.categoryId));
      expect(UthmCatalog.allowedSkillIds, containsAll(job.skillIds));
      expect(job.deadlineAt.isAfter(job.startsAt), isFalse);
      expect(job.startsAt.isBefore(job.endsAt), isTrue);
      final draft = job.toDraft(ownerUid: 'org', organizerName: 'MPP');
      expect(draft['status'], 'draft');
      expect(draft['description'], startsWith(sampleJobMarker));
    }
  });
}
