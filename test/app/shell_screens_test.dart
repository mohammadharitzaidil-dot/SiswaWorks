import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siswaworks/app/app_theme.dart';
import 'package:siswaworks/app/shells/organiser_shell.dart';
import 'package:siswaworks/app/shells/student_shell.dart';
import 'package:siswaworks/core/widgets/skeleton.dart';
import 'package:siswaworks/features/jobs/presentation/job_detail_screen.dart';
import 'package:siswaworks/features/jobs/presentation/organiser_candidates_screen.dart';
import 'package:siswaworks/features/settings/presentation/locale_controller.dart';
import 'package:siswaworks/l10n/app_localizations.dart';

import '../support/fake_firestore.dart';
import '../support/memory_locale_store.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    Widget home, {
    String code = 'ms',
    Size size = const Size(411, 914),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    JobDetailScreen.externalServicesBuilder = (_, _) => const SizedBox();
    addTearDown(() => JobDetailScreen.externalServicesBuilder = null);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: Locale(code),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: home,
      ),
    );
    await tester.pump();
  }

  LocaleController localeController() {
    final controller = LocaleController(store: MemoryLocaleStore('ms'));
    addTearDown(controller.dispose);
    return controller;
  }

  Widget student(FakeFirestore db) => StudentShell(
    db: db,
    uid: 'student',
    email: 'aiman@example.com',
    isReviewer: true,
    localeController: localeController(),
    onSignOut: () {},
  );

  Widget organiser(FakeFirestore db) => OrganiserShell(
    db: db,
    uid: 'org',
    email: 'mpp@example.com',
    approved: true,
    localeController: localeController(),
    onSignOut: () {},
  );

  testWidgets('jobs show a skeleton, never a false timetable prompt', (
    tester,
  ) async {
    final db = seededFirestore()..gate = Completer<void>();
    await mount(tester, student(db));
    expect(find.byType(JobCardsSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Sahkan Jadual Kuliah Anda Dahulu'), findsNothing);

    db.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(JobCardsSkeleton), findsNothing);
    expect(find.text('Petugas Majlis Konvokesyen'), findsOneWidget);
    // Clashes with Monday's class, so it belongs to All Jobs only.
    expect(find.text('Kru Sistem PA Hari Sukan'), findsNothing);
  });

  testWidgets('searching and switching tabs never reopens job listeners', (
    tester,
  ) async {
    final db = seededFirestore();
    await mount(tester, student(db));
    await tester.pumpAndSettle();
    final listeners = db.listenCount;

    await tester.enterText(find.byType(TextField), 'kaunter');
    await tester.pumpAndSettle();
    expect(find.text('Petugas Majlis Konvokesyen'), findsNothing);
    expect(find.text('Pembantu Kaunter Pendaftaran'), findsOneWidget);
    expect(db.listenCount, listeners);

    await tester.tap(find.text('Permohonan'));
    await tester.pumpAndSettle();
    expect(find.text('Semua (2)'), findsOneWidget);
    await tester.tap(find.text('Kerja'));
    await tester.pumpAndSettle();
    expect(find.text('kaunter'), findsOneWidget, reason: 'search is kept');
    expect(db.listenCount, listeners + 1, reason: 'only the applications tab');
  });

  testWidgets('inbox bell counts only unread messages for this user', (
    tester,
  ) async {
    final db = seededFirestore();
    Map<String, dynamic> message(bool read) => {
      'type': 'application_accepted',
      'jobId': 'usher',
      'applicationId': 'usher_student',
      'jobTitle': 'Petugas Majlis Konvokesyen',
      'actorName': '',
      'senderUid': 'org',
      'read': read,
    };
    db.data['inbox/student/items/a'] = message(false);
    db.data['inbox/student/items/b'] = message(false);
    db.data['inbox/student/items/c'] = message(true);
    db.data['inbox/org/items/d'] = message(false);
    await mount(tester, student(db));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Peti Masuk, 2 belum dibaca'), findsOneWidget);
    expect(
      find.byType(SnackBar),
      findsNothing,
      reason: 'messages waiting at start-up are not announced',
    );
  });

  testWidgets('students see filled places, not the applicant total', (
    tester,
  ) async {
    final db = seededFirestore();
    await mount(
      tester,
      JobDetailScreen(
        db: db,
        jobId: 'usher',
        uid: 'student',
        isOrganization: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('tempat diisi'), findsOneWidget);
    expect(find.textContaining('Pemohon:'), findsNothing);
  });

  testWidgets('a failed load offers a retry that recovers', (tester) async {
    final db = seededFirestore()..fail = true;
    await mount(tester, student(db));
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuatkan senarai kerja'), findsOneWidget);

    db.fail = false;
    await tester.tap(find.text('Cuba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Petugas Majlis Konvokesyen'), findsOneWidget);
  });

  testWidgets('job details keep Apply pinned on screen', (tester) async {
    await mount(
      tester,
      JobDetailScreen(
        db: seededFirestore(),
        jobId: 'desk',
        uid: 'student',
        isOrganization: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pembantu Kaunter Pendaftaran'), findsOneWidget);
    expect(find.text('Mohon Kerja Ini').hitTestable(), findsOneWidget);
  });

  testWidgets('profile shows Save only after an edit', (tester) async {
    await mount(tester, student(seededFirestore()));
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan Profil & Kemahiran'), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'Aiman');
    await tester.pumpAndSettle();
    expect(
      find.text('Simpan Profil & Kemahiran').hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('skeleton stops animating when reduced motion is on', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await mount(tester, const AppShellSkeleton());
    // Would time out if the shimmer kept scheduling frames.
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonBox), findsWidgets);
  });

  // Every tab, loading and loaded, must lay out without overflow both on a
  // normal phone and on a small phone with enlarged text.
  for (final (size, scale) in [
    (const Size(411, 914), 1.0),
    (const Size(320, 568), 1.6),
  ]) {
    for (final code in ['ms', 'en']) {
      testWidgets('all tabs fit ${size.width.toInt()}px at ${scale}x ($code)', (
        tester,
      ) async {
        for (final build in [student, organiser]) {
          for (var tab = 0; tab < 4; tab++) {
            final db = seededFirestore();
            await mount(
              tester,
              KeyedSubtree(key: UniqueKey(), child: build(db)),
              code: code,
              size: size,
              textScale: scale,
            );
            db.gate = Completer<void>();
            await tester.tap(find.byType(NavigationDestination).at(tab));
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: 'loading tab $tab');
            db.gate!.complete();
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'loaded tab $tab');
          }
        }
        for (final organization in [false, true]) {
          await mount(
            tester,
            JobDetailScreen(
              key: UniqueKey(),
              db: seededFirestore(),
              jobId: 'usher',
              uid: organization ? 'org' : 'student',
              isOrganization: organization,
            ),
            code: code,
            size: size,
            textScale: scale,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'job detail');
        }
        await mount(
          tester,
          OrganiserCandidatesScreen(
            db: seededFirestore(),
            uid: 'org',
            jobId: 'usher',
            jobTitle: 'Petugas Majlis Konvokesyen',
          ),
          code: code,
          size: size,
          textScale: scale,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'candidates');

        await mount(
          tester,
          KeyedSubtree(key: UniqueKey(), child: organiser(seededFirestore())),
          code: code,
          size: size,
          textScale: scale,
        );
        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();
        final checkout = find.byIcon(Icons.shopping_cart_checkout);
        await tester.scrollUntilVisible(
          checkout,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(checkout);
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.verified_outlined), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'premium checkout');
      });
    }
  }
}
