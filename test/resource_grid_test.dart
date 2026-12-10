import 'package:codess_study_hub/data/models/academic_resource.dart';
import 'package:codess_study_hub/shared/widgets/resources/resource_grid.dart';
import 'package:codess_study_hub/shared/widgets/resources/resource_tag_watermark.dart';
import 'package:codess_study_hub/shared/widgets/resources/resource_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const longTitle =
    'Worked examples and common mistakes to review before the database systems examination';
const longTag = 'Complete handwritten database systems revision notes';
const resources = [
  AcademicResource(
    id: 'one',
    subjectOfferingId: 'dbms',
    title: longTitle,
    type: AcademicResourceType.notes,
    documentReference: 'mock:one',
    approvalStatus: ResourceApprovalStatus.approved,
    adminTag: longTag,
    unit: 'Units I and II',
  ),
  AcademicResource(
    id: 'two',
    subjectOfferingId: 'dbms',
    title: 'Question paper',
    type: AcademicResourceType.pyq,
    documentReference: 'mock:two',
    approvalStatus: ResourceApprovalStatus.approved,
    examinationYear: 2025,
    examinationType: 'Mid term',
  ),
  AcademicResource(
    id: 'three',
    subjectOfferingId: 'dbms',
    title: 'Viva practice',
    type: AcademicResourceType.lab,
    documentReference: 'mock:three',
    approvalStatus: ResourceApprovalStatus.approved,
    adminTag: 'Viva',
  ),
];

Future<void> buildGrid(
  WidgetTester tester,
  double width, {
  double scale = 1,
  ValueChanged<AcademicResource>? onOpen,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 800));
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: ResourceGrid(resources: resources, onOpen: onOpen ?? (_) {}),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Grid follows available content width', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final tiles = find.byType(ResourceTile);
    for (final (width, columns) in [(1024.0, 3), (800.0, 2), (600.0, 1)]) {
      await buildGrid(tester, width);
      final first = tester.getTopLeft(tiles.first);
      for (var index = 0; index < resources.length; index++) {
        final position = tester.getTopLeft(tiles.at(index));
        if (index < columns) {
          expect(position.dy, first.dy);
        } else {
          expect(position.dy, greaterThan(first.dy));
        }
      }
    }
  });

  for (final width in [320.0, 375.0]) {
    testWidgets('Tiles fit at ${width.toInt()}px with enlarged text', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await buildGrid(tester, width, scale: 2);
      final tiles = find.byType(ResourceTile);
      final taggedTile = tiles.first;
      final untaggedTile = tiles.at(1);
      final watermark = find.descendant(
        of: taggedTile,
        matching: find.byType(ResourceTagWatermark),
      );
      final firstBounds = tester.getRect(taggedTile);
      final watermarkBounds = tester.getRect(watermark);
      expect(watermarkBounds.bottomLeft, firstBounds.bottomLeft);
      expect(watermarkBounds.right, firstBounds.right);
      expect(find.text(longTag.toUpperCase()), findsOneWidget);
      expect(
        find.descendant(
          of: untaggedTile,
          matching: find.byType(ResourceTagWatermark),
        ),
        findsNothing,
      );
      expect(tester.getRect(find.text(longTitle)).height, greaterThan(100));
      expect(find.text('Units I and II'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Entire tiles open by pointer and keyboard', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final opened = <AcademicResource>[];
    await buildGrid(tester, 1024, onOpen: opened.add);
    final tiles = find.byType(ResourceTile);
    await tester.tapAt(tester.getTopRight(tiles.at(1)) + const Offset(-10, 12));
    expect(opened, [resources[1]]);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(opened, hasLength(2));
    expect(opened.last.id, isNot(resources[1].id));
  });
}
