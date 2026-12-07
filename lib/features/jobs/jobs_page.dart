import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/bilingual.dart';
import 'presentation/organiser_posts_tab.dart';
import 'presentation/student_jobs_tab.dart';

/// Standalone wrapper preserved for pre-approval organiser draft management
/// and direct route navigation.
class JobsPage extends StatelessWidget {
  const JobsPage({
    super.key,
    required this.db,
    required this.uid,
    required this.organization,
    required this.approved,
  });

  final FirebaseFirestore db;
  final String uid;
  final bool organization;
  final bool approved;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        organization
            ? tr(context, en: 'Organization Jobs', ms: 'Iklan Organisasi')
            : tr(context, en: 'Campus Jobs', ms: 'Kerja Kampus'),
      ),
    ),
    body: SafeArea(
      child: organization
          ? OrganiserPostsTab(db: db, uid: uid, approved: approved)
          : StudentJobsTab(db: db, uid: uid),
    ),
  );
}
