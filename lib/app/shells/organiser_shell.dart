import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/bilingual.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/emulator_badge.dart';
import '../../core/widgets/ui_kit.dart';
import '../../features/jobs/presentation/organiser_posts_tab.dart';
import '../../features/premium/presentation/organiser_dashboard_tab.dart';
import '../../features/premium/presentation/organiser_premium_tab.dart';
import '../../features/profile/presentation/organiser_profile_tab.dart';
import '../../features/settings/presentation/locale_controller.dart';
import 'student_shell.dart';
import '../../features/notifications/presentation/inbox_bell.dart';

class OrganiserShell extends StatefulWidget {
  const OrganiserShell({
    super.key,
    required this.db,
    required this.uid,
    required this.email,
    required this.approved,
    required this.localeController,
    required this.onSignOut,
    this.onOpenTutorial,
  });

  final FirebaseFirestore db;
  final String uid;
  final String? email;
  final bool approved;
  final LocaleController localeController;
  final VoidCallback onSignOut;
  final VoidCallback? onOpenTutorial;

  @override
  State<OrganiserShell> createState() => _OrganiserShellState();
}

class _OrganiserShellState extends State<OrganiserShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tutorialAction =
        widget.onOpenTutorial ??
        StudentShell.tutorialLauncherBuilder?.call(context);

    final titles = [
      tr(context, en: 'Organiser Dashboard', ms: 'Papan Pemuka Penganjur'),
      tr(context, en: 'My Job Posts', ms: 'Iklan Saya'),
      tr(context, en: 'Premium & Quota', ms: 'Premium & Kuota'),
      tr(context, en: 'Organiser Profile', ms: 'Profil Organisasi'),
    ];

    final pages = [
      OrganiserDashboardTab(
        db: widget.db,
        uid: widget.uid,
        approved: widget.approved,
        onNavigateToPosts: () => setState(() => _index = 1),
        onNavigateToPremium: () => setState(() => _index = 2),
      ),
      OrganiserPostsTab(
        db: widget.db,
        uid: widget.uid,
        approved: widget.approved,
      ),
      OrganiserPremiumTab(
        db: widget.db,
        uid: widget.uid,
        approved: widget.approved,
      ),
      OrganiserProfileTab(
        db: widget.db,
        uid: widget.uid,
        email: widget.email,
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
          InboxBell(db: widget.db, uid: widget.uid, isOrganization: true),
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
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: tr(context, en: 'Dashboard', ms: 'Utama'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.post_add_outlined),
            selectedIcon: const Icon(Icons.list_alt),
            label: tr(context, en: 'My Posts', ms: 'Iklan Saya'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.workspace_premium_outlined),
            selectedIcon: const Icon(Icons.workspace_premium),
            label: tr(context, en: 'Premium', ms: 'Premium'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.business_outlined),
            selectedIcon: const Icon(Icons.business),
            label: tr(context, en: 'Profile', ms: 'Profil'),
          ),
        ],
      ),
    );
  }
}
