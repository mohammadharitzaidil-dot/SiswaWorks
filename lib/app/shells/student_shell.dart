import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/bilingual.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/emulator_badge.dart';
import '../../core/widgets/ui_kit.dart';
import '../../features/jobs/presentation/student_applications_tab.dart';
import '../../features/jobs/presentation/student_jobs_tab.dart';
import '../../features/profile/presentation/student_profile_tab.dart';
import '../../features/settings/presentation/locale_controller.dart';
import '../../features/timetable/presentation/student_timetable_tab.dart';
import '../../features/notifications/presentation/inbox_bell.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({
    super.key,
    required this.db,
    required this.uid,
    required this.email,
    required this.isReviewer,
    required this.localeController,
    required this.onSignOut,
    this.onOpenTutorial,
  });

  static VoidCallback Function(BuildContext context)? tutorialLauncherBuilder;

  final FirebaseFirestore db;
  final String uid;
  final String? email;
  final bool isReviewer;
  final LocaleController localeController;
  final VoidCallback onSignOut;
  final VoidCallback? onOpenTutorial;

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tutorialAction =
        widget.onOpenTutorial ??
        StudentShell.tutorialLauncherBuilder?.call(context);

    final titles = [
      tr(context, en: 'Campus Jobs', ms: 'Kerja Kampus'),
      tr(context, en: 'My Timetable', ms: 'Jadual Kuliah'),
      tr(context, en: 'My Applications', ms: 'Permohonan Saya'),
      tr(context, en: 'Student Profile', ms: 'Profil Pelajar'),
    ];

    final pages = [
      StudentJobsTab(
        db: widget.db,
        uid: widget.uid,
        onNavigateToTimetable: () => setState(() => _index = 1),
        onNavigateToProfile: () => setState(() => _index = 3),
      ),
      StudentTimetableTab(db: widget.db, uid: widget.uid),
      StudentApplicationsTab(db: widget.db, uid: widget.uid),
      StudentProfileTab(
        db: widget.db,
        uid: widget.uid,
        email: widget.email,
        isReviewer: widget.isReviewer,
        localeController: widget.localeController,
        onSignOut: widget.onSignOut,
        onOpenTutorial: tutorialAction,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const AppLogo(size: 34),
            const SizedBox(width: 10),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, ?current],
                ),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: animation.drive(
                      Tween(begin: const Offset(0, 0.3), end: Offset.zero),
                    ),
                    child: child,
                  ),
                ),
                child: Text(
                  titles[_index],
                  key: ValueKey(_index),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
        actions: [
          const EmulatorEnvironmentBadge(),
          InboxBell(db: widget.db, uid: widget.uid, isOrganization: false),
          if (tutorialAction != null)
            IconButton(
              tooltip: tr(
                context,
                en: 'Help & Video Tutorial',
                ms: 'Bantuan & Video Tutorial',
              ),
              icon: const Icon(Icons.help_outline),
              onPressed: tutorialAction,
            ),
        ],
      ),
      body: SafeArea(
        child: LazyTabStack(index: _index, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _index = i);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.work_outline),
            selectedIcon: const Icon(Icons.work),
            label: tr(context, en: 'Jobs', ms: 'Kerja'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month),
            label: tr(context, en: 'Timetable', ms: 'Jadual'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.assignment_outlined),
            selectedIcon: const Icon(Icons.assignment),
            label: tr(context, en: 'Applications', ms: 'Permohonan'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: tr(context, en: 'Profile', ms: 'Profil'),
          ),
        ],
      ),
    );
  }
}
