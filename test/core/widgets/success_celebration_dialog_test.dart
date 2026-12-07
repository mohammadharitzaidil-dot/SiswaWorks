import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siswaworks/core/widgets/success_celebration_dialog.dart';
import 'package:siswaworks/l10n/app_localizations.dart';

void main() {
  testWidgets('SuccessCelebrationDialog renders, replays animation, and dismisses', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => SuccessCelebrationDialog.show(
                  context,
                  'Application Submitted!',
                  'Pending organiser review.',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Application Submitted!'), findsOneWidget);
    expect(find.text('Replay'), findsOneWidget);

    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Application Submitted!'), findsNothing);
  });
}
