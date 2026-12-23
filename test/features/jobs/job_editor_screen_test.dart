import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siswaworks/app/app_theme.dart';
import 'package:siswaworks/core/l10n/bilingual.dart';
import 'package:siswaworks/features/jobs/presentation/job_editor_screen.dart';

import '../../support/fake_firestore.dart';

void main() {
  final year = DateTime.now().year + 1;

  Future<void> publish(
    WidgetTester tester, {
    required DateTime deadline,
  }) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = FakeFirestore({
      'jobs/draft': {
        'title': 'Graphic Designer',
        'description': 'Design posters.',
        'venue': 'DSI',
        'payAmountSen': 5000,
        'requiredCount': 2,
        'revision': 1,
        'status': 'draft',
        'startsAt': Timestamp.fromDate(fromMytComponents(year, 12, 28, 9)),
        'endsAt': Timestamp.fromDate(fromMytComponents(year + 1, 2, 28, 17)),
        'deadlineAt': Timestamp.fromDate(deadline),
      },
    });
    final draft = await tester.runAsync(
      () => db.collection('jobs').doc('draft').snapshots().first,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: JobEditorScreen(
          db: db,
          uid: 'org',
          approved: true,
          existingDoc: draft,
        ),
      ),
    );
    final button = find.textContaining('Publish Job');
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('a job lasting two months passes validation', (tester) async {
    await publish(tester, deadline: fromMytComponents(year, 12, 27, 17));
    // The fake database cannot write, so reaching it proves validation passed.
    expect(find.textContaining('Please fix'), findsNothing);
    expect(find.textContaining('Could not save'), findsOneWidget);
  });

  testWidgets('a deadline after the start is shown on the field and summary', (
    tester,
  ) async {
    await publish(tester, deadline: fromMytComponents(year, 12, 29, 9));
    expect(find.text('Please fix 1 item(s)').hitTestable(), findsOneWidget);
    expect(
      find.text(
        'The application deadline must not be later than the work start.',
      ),
      findsNWidgets(2),
    );
  });
}
