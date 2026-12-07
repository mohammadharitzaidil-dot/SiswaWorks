import 'package:cloud_firestore/cloud_firestore.dart';

class JobListing {
  const JobListing({
    required this.id,
    required this.ownerOrgUid,
    required this.status,
    required this.title,
    required this.description,
    required this.venue,
    required this.payAmountSen,
    required this.payBasis,
    required this.currency,
    required this.requiredCount,
    required this.applicantCount,
    required this.acceptedCount,
    required this.revision,
    this.startsAt,
    this.endsAt,
    this.deadlineAt,
    this.publishedAt,
    this.venueId,
    this.categoryId,
    this.requiredSkillIds = const [],
    this.organizerName,
    this.isPremiumSnapshot = false,
  });

  final String id;
  final String ownerOrgUid;
  final String status;
  final String title;
  final String description;
  final String venue;
  final int payAmountSen;
  final String payBasis;
  final String currency;
  final int requiredCount;
  final int applicantCount;
  final int acceptedCount;
  final int revision;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final DateTime? deadlineAt;
  final DateTime? publishedAt;
  final String? venueId;
  final String? categoryId;
  final List<String> requiredSkillIds;
  final String? organizerName;
  final bool isPremiumSnapshot;

  double get payAmountRm => payAmountSen / 100.0;

  bool isOpenForIntake(DateTime now) =>
      status == 'open' &&
      deadlineAt != null &&
      startsAt != null &&
      deadlineAt!.isAfter(now) &&
      startsAt!.isAfter(now) &&
      acceptedCount < requiredCount;

  factory JobListing.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? const <String, dynamic>{};
    final rawSkills = d['requiredSkillIds'];
    return JobListing(
      id: doc.id,
      ownerOrgUid: d['ownerOrgUid'] as String? ?? '',
      status: d['status'] as String? ?? 'draft',
      title: d['title'] as String? ?? '',
      description: d['description'] as String? ?? '',
      venue: d['venue'] as String? ?? '',
      payAmountSen: (d['payAmountSen'] as num?)?.toInt() ?? 0,
      payBasis: d['payBasis'] as String? ?? 'shift',
      currency: d['currency'] as String? ?? 'MYR',
      requiredCount: (d['requiredCount'] as num?)?.toInt() ?? 1,
      applicantCount: (d['applicantCount'] as num?)?.toInt() ?? 0,
      acceptedCount: (d['acceptedCount'] as num?)?.toInt() ?? 0,
      revision: (d['revision'] as num?)?.toInt() ?? 0,
      startsAt: (d['startsAt'] as Timestamp?)?.toDate(),
      endsAt: (d['endsAt'] as Timestamp?)?.toDate(),
      deadlineAt: (d['deadlineAt'] as Timestamp?)?.toDate(),
      publishedAt: (d['publishedAt'] as Timestamp?)?.toDate(),
      venueId: d['venueId'] as String?,
      categoryId: d['categoryId'] as String?,
      requiredSkillIds: rawSkills is Iterable
          ? rawSkills.whereType<String>().toList()
          : const [],
      organizerName: d['organizerName'] as String?,
      isPremiumSnapshot: d['isPremiumSnapshot'] == true,
    );
  }
}

class JobApplicationRecord {
  const JobApplicationRecord({
    required this.id,
    required this.jobId,
    required this.studentId,
    required this.ownerOrgUid,
    required this.jobTitle,
    required this.displayName,
    required this.skillIds,
    required this.status,
    this.submittedAt,
    this.decidedAt,
  });

  final String id;
  final String jobId;
  final String studentId;
  final String ownerOrgUid;
  final String jobTitle;
  final String displayName;
  final List<String> skillIds;
  final String status;
  final DateTime? submittedAt;
  final DateTime? decidedAt;

  factory JobApplicationRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? const <String, dynamic>{};
    final rawSkills = d['skillIds'];
    return JobApplicationRecord(
      id: doc.id,
      jobId: d['jobId'] as String? ?? '',
      studentId: d['studentId'] as String? ?? '',
      ownerOrgUid: d['ownerOrgUid'] as String? ?? '',
      jobTitle: d['jobTitle'] as String? ?? '',
      displayName: d['displayName'] as String? ?? '',
      skillIds: rawSkills is Iterable
          ? rawSkills.whereType<String>().toList()
          : const [],
      status: d['status'] as String? ?? 'pending',
      submittedAt: (d['submittedAt'] as Timestamp?)?.toDate(),
      decidedAt: (d['decidedAt'] as Timestamp?)?.toDate(),
    );
  }
}
