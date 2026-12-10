import 'package:codess_study_hub/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _openHome(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final dispatcher = tester.binding.platformDispatcher;
  dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
    disableAnimations: true,
  );
  addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(const StudyHubApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Desktop search validates and resolves a typed alias', (
    tester,
  ) async {
    await _openHome(tester, const Size(1366, 800));
    expect(
      find.text('Less searching.\nMore studying.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Enter a subject.'), findsNothing);
    await tester.tap(find.byTooltip('Search subjects'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a subject.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '  sQL  ');
    await tester.pumpAndSettle();
    expect(find.text('Enter a subject.'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Results for “sQL”'), findsOneWidget);
    expect(find.text('Database Management Systems'), findsOneWidget);
  });

  testWidgets('Popular search navigates on compact screens', (tester) async {
    await _openHome(tester, const Size(320, 740));
    await tester.ensureVisible(find.text('OS'));
    await tester.tap(find.text('OS'));
    await tester.pumpAndSettle();
    expect(find.text('Operating Systems'), findsOneWidget);
  });

  testWidgets(
    'College browsing resets the branch and preserves selected filters',
    (tester) async {
      await _openHome(tester, const Size(850, 900));
      expect(find.text('Required'), findsNothing);

      Future<void> choose(int fieldIndex, String option) async {
        final field = find.byIcon(Icons.expand_more_rounded).at(fieldIndex);
        await tester.ensureVisible(field);
        await tester.tap(field, warnIfMissed: true);
        await tester.pumpAndSettle();
        await tester.tap(find.text(option).last);
        await tester.pumpAndSettle();
      }

      await choose(0, 'DTU');
      expect(find.text('Required'), findsNothing);
      await choose(1, 'Mechanical');
      await choose(0, 'IIIT Delhi');
      expect(find.text('Select branch'), findsOneWidget);
      expect(find.text('Required'), findsNothing);
      final explore = find.widgetWithText(OutlinedButton, 'Explore subjects');
      await tester.ensureVisible(explore);
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsNWidgets(2));
      await choose(1, 'Computer Science and AI');
      expect(find.text('Required'), findsOneWidget);
      await choose(2, '8');
      expect(find.text('Required'), findsNothing);
      await tester.ensureVisible(explore);
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(
        find.text('IIIT Delhi · Computer Science and AI · Semester 8'),
        findsOneWidget,
      );
    },
  );
}
