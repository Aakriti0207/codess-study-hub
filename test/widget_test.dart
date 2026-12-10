import 'package:codess_study_hub/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  testWidgets(
    'Homepage autocomplete overlays the layout and opens the keyboard selection',
    (tester) async {
      await _openHome(tester, const Size(1366, 800));
      final hero = find.text(
        'Less searching.\nMore studying.',
        findRichText: true,
      );
      final explore = find.text('Explore subjects');
      final search = find.byType(TextField);
      final before = tester.getTopLeft(explore);

      await tester.enterText(search, '  sQL  ');
      await tester.pumpAndSettle();
      expect(find.text('Database Management Systems'), findsOneWidget);
      expect(find.text('DBMS · DTU'), findsOneWidget);
      expect(tester.getTopLeft(explore), before);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('DBMS · DTU'), findsNothing);

      await tester.enterText(search, 'unknown subject');
      await tester.pumpAndSettle();
      expect(find.text('No subjects match your search.'), findsOneWidget);
      await tester.tap(hero);
      await tester.pumpAndSettle();
      expect(find.text('No subjects match your search.'), findsNothing);

      await tester.enterText(search, 'DAA');
      await tester.pumpAndSettle();
      expect(find.text('DAA · DTU'), findsOneWidget);
      expect(find.text('DAA · NSUT'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        find.text('NSUT · Computer Science · Semester 4 · DAA'),
        findsWidgets,
      );
      expect(find.text('Lab'), findsOneWidget);
      expect(find.text('Search results'), findsNothing);
    },
  );

  testWidgets(
    'Popular chips populate suggestions and open the selected subject on compact screens',
    (tester) async {
      await _openHome(tester, const Size(320, 740));
      final chip = find.widgetWithText(ActionChip, 'OS');
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.text('OS · IGDTUW').hitTestable(), findsOneWidget);
      await tester.tap(find.text('OS · IGDTUW'));
      await tester.pumpAndSettle();
      expect(
        find
            .text('IGDTUW · Information Technology · Semester 5 · OS')
            .hitTestable(),
        findsOneWidget,
      );
      expect(find.byTooltip('Close assistant').hitTestable(), findsNothing);
    },
  );

  testWidgets(
    'College filters reset the branch and show offerings directly on the homepage',
    (tester) async {
      await _openHome(tester, const Size(850, 900));

      Future<void> choose(int fieldIndex, String option) async {
        final field = find.byIcon(Icons.expand_more_rounded).at(fieldIndex);
        await tester.ensureVisible(field);
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.tap(find.text(option).last);
        await tester.pumpAndSettle();
      }

      await choose(0, 'DTU');
      await choose(1, 'Mechanical');
      await choose(0, 'IIIT Delhi');
      expect(find.text('Select branch'), findsOneWidget);
      final explore = find.widgetWithText(OutlinedButton, 'Explore subjects');
      await tester.ensureVisible(explore);
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsNWidgets(2));
      await choose(1, 'Computer Science');
      await choose(2, '5');
      expect(find.text('Required'), findsNothing);
      expect(find.text('CN · IIIT Delhi').hitTestable(), findsOneWidget);
      expect(find.text('Browse subjects'), findsNothing);
      await tester.tap(find.text('CN · IIIT Delhi'));
      await tester.pumpAndSettle();
      expect(
        find.text('IIIT Delhi · Computer Science · Semester 5 · CN'),
        findsWidgets,
      );
    },
  );
}
