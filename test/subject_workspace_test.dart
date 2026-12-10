import 'package:codess_study_hub/app/router.dart';
import 'package:codess_study_hub/core/theme/app_theme.dart';
import 'package:codess_study_hub/data/mock/subject_offerings.dart';
import 'package:codess_study_hub/shared/widgets/resources/resource_grid.dart';
import 'package:codess_study_hub/shared/widgets/subject_search_field.dart';
import 'package:codess_study_hub/shared/widgets/tubelight_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _openOffering(
  WidgetTester tester,
  String offeringId, {
  Size size = const Size(1200, 900),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = createRouter();
  addTearDown(router.dispose);
  router.go('/subjects/$offeringId');
  await tester.pumpWidget(
    MaterialApp.router(theme: appTheme, routerConfig: router),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Tubelight stays aligned after a resize and Lab removal', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(1100, 400));

    Future<void> buildTabs(List<String> labels, int selectedIndex) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: TubelightTabBar(
                labels: labels,
                selectedIndex: selectedIndex,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final indicator = find.descendant(
      of: find.byType(TubelightTabBar),
      matching: find.byType(PositionedDirectional),
    );
    const labels = ['Syllabus', 'Notes', 'PYQs', 'Playlists', 'Lab'];
    await buildTabs(labels, 0);
    final startX = tester.getCenter(indicator).dx;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: TubelightTabBar(
              labels: labels,
              selectedIndex: 4,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 65));
    final inFlightX = tester.getCenter(indicator).dx;
    expect(
      inFlightX,
      inExclusiveRange(startX, tester.getCenter(find.text('Lab')).dx),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(indicator).dx,
      closeTo(tester.getCenter(find.text('Lab')).dx, .5),
    );

    await tester.binding.setSurfaceSize(const Size(210, 400));
    await buildTabs(labels.take(4).toList(), 3);
    final selected = find.text('Playlists');
    expect(selected.hitTestable(), findsOneWidget);
    expect(
      tester.getCenter(indicator).dx,
      closeTo(tester.getCenter(selected).dx, .5),
    );
  });
  testWidgets('Workspace retains multiple expanded units across tab switches', (
    tester,
  ) async {
    await _openOffering(tester, 'dtu-cse-s4-dbms');
    final offering = subjectOfferings.firstWhere(
      (item) => item.id == 'dtu-cse-s4-dbms',
    );
    expect(find.text(offering.syllabus[0]), findsNothing);
    final secondUnit = find.text('UNIT II');
    final collapsedY = tester.getTopLeft(secondUnit).dy;
    await tester.tap(find.text('UNIT I'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final openingY = tester.getTopLeft(secondUnit).dy;
    await tester.pumpAndSettle();
    final expandedY = tester.getTopLeft(secondUnit).dy;
    expect(openingY, greaterThan(collapsedY));
    expect(expandedY, greaterThan(openingY));
    await tester.tap(find.text('UNIT I'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.getTopLeft(secondUnit).dy,
      inExclusiveRange(collapsedY, expandedY),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(secondUnit).dy, closeTo(collapsedY, .5));
    await _tap(tester, find.text('UNIT I'));
    await _tap(tester, secondUnit);
    expect(find.text(offering.syllabus[0]), findsOneWidget);
    expect(find.text(offering.syllabus[1]), findsOneWidget);

    await _tap(tester, find.text('Notes'));
    expect(find.byType(ResourceGrid), findsOneWidget);
    expect(find.text('Unit 1 Complete'), findsOneWidget);
    await _tap(tester, find.text('Unit 1 Complete'));
    expect(find.textContaining('Illustrative mock resource'), findsOneWidget);
    await _tap(tester, find.text('Close'));
    final notesTab = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Notes'),
    );
    notesTab.focusNode!.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.byType(ResourceGrid), findsOneWidget);
    expect(find.text('Mid Semester Question Paper'), findsOneWidget);
    await _tap(tester, find.text('Syllabus'));
    expect(find.text(offering.syllabus[0]), findsOneWidget);
    expect(find.text(offering.syllabus[1]), findsOneWidget);
  });

  testWidgets('Lab availability and search results reflect the offering', (
    tester,
  ) async {
    await _openOffering(tester, 'dtu-cse-s4-daa');
    expect(find.text('Lab'), findsNothing);
    expect(
      find.text('DTU · Computer Science · Semester 4 · DAA'),
      findsWidgets,
    );
    expect(find.byTooltip('Search'), findsNothing);
    expect(find.byTooltip('Subjects'), findsNothing);
    expect(
      tester.getSize(find.byType(SubjectSearchField)),
      const Size(312, 48),
    );
    final search = find.descendant(
      of: find.byType(SubjectSearchField),
      matching: find.byType(TextField),
    );
    await tester.enterText(search, 'NSUT');
    await tester.pumpAndSettle();
    expect(find.text('DAA · DTU'), findsNothing);
    expect(find.text('DAA · NSUT'), findsOneWidget);
    await _tap(tester, find.byTooltip('Clear subject search'));
    expect(find.text('DAA · NSUT'), findsNothing);
    await tester.enterText(search, 'algorithms');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('DAA · NSUT'));
    expect(
      find.text('NSUT · Computer Science · Semester 4 · DAA'),
      findsWidgets,
    );
    await _tap(tester, find.text('Lab'));
    expect(find.text('Measure sorting performance'), findsOneWidget);
  });

  testWidgets(
    'Compact workspace scrolls its tabs and shows an assistant sheet above navigation',
    (tester) async {
      await _openOffering(
        tester,
        'dtu-cse-s4-dbms',
        size: const Size(320, 700),
      );
      final search = tester.getRect(find.byType(SubjectSearchField));
      expect(search.right, 304);
      expect(search.width, lessThan(312));
      expect(search.height, 48);
      final lab = find.text('Lab');
      final tabs = find
          .ancestor(of: lab, matching: find.byType(SingleChildScrollView))
          .first;
      await tester.ensureVisible(tabs);
      await tester.drag(tabs, const Offset(-160, 0), warnIfMissed: true);
      await tester.pumpAndSettle();
      await _tap(tester, lab);
      expect(find.byType(ResourceGrid), findsOneWidget);
      expect(find.text('Complete DBMS Practical File'), findsOneWidget);
      await _tap(tester, find.byTooltip('Open mock AI assistant'));
      expect(find.text('AI Assistant · Mock'), findsOneWidget);
      expect(find.text('Try a prompt for Lab'), findsOneWidget);
      expect(
        tester.getBottomLeft(find.byTooltip('Close assistant')).dy,
        lessThan(tester.getTopLeft(find.byTooltip('Profile')).dy),
      );
      await tester.binding.setSurfaceSize(const Size(700, 360));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byTooltip('Close assistant'));
      expect(find.byTooltip('Close assistant').hitTestable(), findsNothing);
    },
  );

  testWidgets(
    'Desktop assistant moves, resizes, updates prompts and preserves mock messages',
    (tester) async {
      await _openOffering(tester, 'igdtuw-it-s5-os');
      expect(find.byTooltip('Close assistant').hitTestable(), findsOneWidget);
      expect(find.byTooltip('Open mock AI assistant'), findsNothing);
      final header = find.byKey(const ValueKey('assistant-header'));
      final panel = find.byKey(const ValueKey('assistant-panel'));
      final oldOrigin = tester.getTopLeft(header);
      await tester.drag(header, const Offset(-170, -120));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dx, lessThan(oldOrigin.dx));
      expect(tester.getTopLeft(header).dy, lessThan(oldOrigin.dy));

      const directions = {
        'top': Offset(0, -30),
        'bottom': Offset(0, 30),
        'left': Offset(-30, 0),
        'right': Offset(30, 0),
        'topLeft': Offset(-30, -30),
        'topRight': Offset(30, -30),
        'bottomLeft': Offset(-30, 30),
        'bottomRight': Offset(30, 30),
      };
      for (final MapEntry(key: name, value: delta) in directions.entries) {
        final handle = find.byKey(ValueKey('assistant-resize-$name'));
        final before = tester.getRect(panel);
        await tester.drag(handle, delta);
        await tester.pumpAndSettle();
        final after = tester.getRect(panel);
        expect(
          after.left,
          closeTo(before.left + (delta.dx < 0 ? delta.dx : 0), 1),
        );
        expect(
          after.right,
          closeTo(before.right + (delta.dx > 0 ? delta.dx : 0), 1),
        );
        expect(
          after.top,
          closeTo(before.top + (delta.dy < 0 ? delta.dy : 0), 1),
        );
        expect(
          after.bottom,
          closeTo(before.bottom + (delta.dy > 0 ? delta.dy : 0), 1),
        );
        await tester.drag(handle, -delta);
        await tester.pumpAndSettle();
        expect(tester.getRect(panel), before);
      }

      await tester.binding.setSurfaceSize(const Size(820, 550));
      await tester.pumpAndSettle();
      final bounded = tester.getRect(panel);
      expect(bounded.right, lessThan(820));
      expect(bounded.bottom, lessThan(550));
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      await tester.pumpAndSettle();

      await _tap(tester, find.text('Summarize Unit I'));
      expect(find.textContaining('Mock reply'), findsOneWidget);
      await _tap(tester, find.byTooltip('Close assistant'));
      await _tap(tester, find.text('Notes'));
      await _tap(tester, find.byTooltip('Open mock AI assistant'));
      expect(find.text('Try a prompt for Notes'), findsOneWidget);
      expect(find.textContaining('Mock reply'), findsOneWidget);
      expect(
        find.text('IGDTUW · Information Technology · Semester 5 · OS'),
        findsNWidgets(2),
      );
    },
  );
}
