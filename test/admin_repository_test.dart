import 'package:codess_study_hub/app/router.dart';
import 'package:codess_study_hub/core/theme/app_theme.dart';
import 'package:codess_study_hub/data/models/academic_resource.dart';
import 'package:codess_study_hub/data/models/contribution.dart';
import 'package:codess_study_hub/data/repositories/admin_repository.dart';
import 'package:codess_study_hub/data/repositories/contribution_repository.dart';
import 'package:codess_study_hub/data/repositories/resource_repository.dart';
import 'package:codess_study_hub/data/repositories/saved_resource_repository.dart';
import 'package:codess_study_hub/features/saved/saved_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Future<SharedPreferences> preferences;
  late MockContributionRepository contributions;
  late MockAdminRepository admin;
  late ResourceRepository resources;
  var student = true;
  var moderator = false;
  var administrator = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = SharedPreferences.getInstance();
    student = true;
    moderator = false;
    administrator = false;
    resources = const ResourceRepository();
    await resources.restore(preferences);
    contributions = MockContributionRepository(
      preferences,
      () => student ? 'codess-demo-student' : null,
      canModerate: () => moderator || administrator,
    );
    admin = MockAdminRepository(
      preferences: preferences,
      contributions: contributions,
      canModerate: () => moderator || administrator,
      canAdminister: () => administrator,
      resources: resources,
    );
  });

  Future<Uint8List> samplePdf() async {
    final data = await rootBundle.load('assets/pdfs/mock-example.pdf');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<ContributionEntry> submitContribution() async {
    final bytes = await samplePdf();
    final request = UploadRequest(
      fileName: 'course-notes.pdf',
      sizeBytes: bytes.length,
    );
    final ticket = await contributions.createUpload(request);
    await contributions.uploadPdf(ticket, Stream.value(bytes));
    return contributions.submit(
      SubmissionRequest(
        uploadId: ticket.uploadId,
        title: 'Submitted course notes',
        courseId: 'dtu-cse-s4-dbms',
        type: AcademicResourceType.notes,
        format: ResourceFormat.handwritten,
        rightsDeclaration: true,
        rightsBasis: 'I created these notes.',
        unitIds: const ['dtu-cse-s4-dbms-unit-1'],
      ),
    );
  }

  test(
    'student role is denied moderation and administrator operations',
    () async {
      expect(() => admin.listContributions(), throwsStateError);
      await expectLater(
        admin.setAdminTag('dtu-cse-s4-dbms-unit-1-notes', 'Custom'),
        throwsStateError,
      );
    },
  );

  test(
    'approval publishes once, retains PDF, and awards points once',
    () async {
      final entry = await submitContribution();
      moderator = true;
      final reviewed = await admin.reviewContribution(
        entry.contribution.id,
        decision: ContributionStatus.approved,
        notes: 'Rights and metadata checked.',
      );

      expect(reviewed.contribution.status, ContributionStatus.approved);
      expect(reviewed.contribution.reviewNotes, 'Rights and metadata checked.');
      expect(await contributions.pointsMine(), 10);
      expect(
        contributions.pdfBytesForContribution(entry.contribution.id),
        isNotNull,
      );
      final resource = resources.approvedById(entry.contribution.resourceId);
      expect(resource, isNotNull);
      expect(resource!.title, 'Submitted course notes');
      expect(resource.subjectOfferingId, 'dtu-cse-s4-dbms');
      expect(resource.format, 'handwritten');
      expect(
        resource.documentReference,
        'contribution:${entry.contribution.id}',
      );
      expect(
        resources
            .approvedForOffering('dtu-cse-s4-dbms', AcademicResourceType.notes)
            .where((item) => item.id == resource.id),
        hasLength(1),
      );
      await expectLater(
        admin.reviewContribution(
          entry.contribution.id,
          decision: ContributionStatus.approved,
          notes: 'Retry',
        ),
        throwsStateError,
      );
      expect(await contributions.pointsMine(), 10);
      final restored = MockContributionRepository(
        preferences,
        () => student ? 'codess-demo-student' : null,
      );
      expect(await restored.pointsMine(), 10);
      expect(
        (await restored.listMine()).single.contribution.status,
        ContributionStatus.approved,
      );
    },
  );

  test(
    'rejection retains feedback, publishes no resource, and awards no points',
    () async {
      final entry = await submitContribution();
      moderator = true;
      final reviewed = await admin.reviewContribution(
        entry.contribution.id,
        decision: ContributionStatus.rejected,
        notes: 'Please confirm the source of the material.',
      );

      expect(reviewed.contribution.status, ContributionStatus.rejected);
      expect(reviewed.contribution.reviewNotes, contains('confirm the source'));
      expect(await contributions.pointsMine(), 0);
      expect(resources.approvedById(entry.contribution.resourceId), isNull);
    },
  );

  test(
    'approval is blocked after restart when the uploaded PDF is unavailable',
    () async {
      final entry = await submitContribution();
      moderator = true;
      final restartedContributions = MockContributionRepository(
        preferences,
        () => student ? 'codess-demo-student' : null,
        canModerate: () => moderator,
      );
      final restartedAdmin = MockAdminRepository(
        preferences: preferences,
        contributions: restartedContributions,
        canModerate: () => moderator,
        canAdminister: () => administrator,
        resources: resources,
      );

      await expectLater(
        restartedAdmin.reviewContribution(
          entry.contribution.id,
          decision: ContributionStatus.approved,
          notes: 'Attempt after restart',
        ),
        throwsStateError,
      );
      expect(
        (await restartedContributions.listForModeration())
            .single
            .contribution
            .status,
        ContributionStatus.pending,
      );
    },
  );

  test('tags validate, clear, and remain administrator-only', () async {
    const resourceId = 'dtu-cse-s4-dbms-unit-1-notes';
    moderator = true;
    await expectLater(
      admin.setAdminTag(resourceId, 'custom'),
      throwsStateError,
    );

    moderator = false;
    administrator = true;
    final updated = await admin.setAdminTag(resourceId, '  Lab Manual  ');
    expect(updated.adminTag, 'Lab Manual');
    await expectLater(
      admin.setAdminTag(resourceId, '   '),
      throwsFormatException,
    );
    await expectLater(
      admin.setAdminTag(resourceId, 'x' * 41),
      throwsFormatException,
    );
    expect((await admin.setAdminTag(resourceId, null)).adminTag, isNull);
    await resources.restore(preferences);
    expect(
      resources.allResources
          .firstWhere((resource) => resource.id == resourceId)
          .adminTag,
      isNull,
    );
  });

  test('unpublished resources disappear from public and saved reads', () async {
    const resourceId = 'dtu-cse-s4-dbms-unit-1-notes';
    final saved = MockSavedResourceRepository(preferences);
    await saved.save('codess-demo-student', resourceId);
    expect(
      (await saved.read('codess-demo-student')).contains(resourceId),
      isTrue,
    );

    moderator = true;
    await admin.updatePublication(
      resourceId,
      ResourcePublicationStatus.unpublished,
    );
    expect(resources.approvedById(resourceId), isNull);
    expect(
      (await saved.read('codess-demo-student')).contains(resourceId),
      isFalse,
    );
    await resources.restore(preferences);
    expect(resources.approvedById(resourceId), isNull);
  });

  test(
    'public reports are resolved separately from publication status',
    () async {
      const resourceId = 'dtu-cse-s4-dbms-unit-1-notes';
      await admin.reportResource(
        resourceId,
        reason: 'incorrect_mapping',
        description: 'This appears under the wrong course.',
      );
      await expectLater(admin.listReports(), throwsStateError);

      moderator = true;
      final report = (await admin.listReports()).single;
      expect(report.status, ReportStatus.unresolved);
      await admin.resolveReport(
        report.id,
        status: ReportStatus.resolved,
        notes: 'Reviewed the course mapping.',
      );
      expect(resources.approvedById(resourceId), isNotNull);
      expect((await admin.listReports()).single.status, ReportStatus.resolved);
      await expectLater(
        admin.resolveReport(
          report.id,
          status: ReportStatus.dismissed,
          notes: '',
        ),
        throwsStateError,
      );
    },
  );

  testWidgets(
    'admin route requires explicit sign-in and fits a mobile viewport',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'mock-study-session': true,
        'mock-study-role': 'student',
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 780);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final router = createRouter()..go('/admin');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        SavedSession(
          child: MaterialApp.router(routerConfig: router, theme: appTheme),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Administrator sign-in'), findsOneWidget);
      expect(find.text('Continue as demo administrator'), findsOneWidget);

      await tester.tap(find.text('Continue as demo administrator'));
      await tester.pumpAndSettle();
      expect(
        find.text('Functional mock prototype · local device state only'),
        findsOneWidget,
      );
      expect(find.text('Overview'), findsWidgets);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Contributions'));
      await tester.pumpAndSettle();
      expect(find.text('Search submissions'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'no matching item');
      await tester.pumpAndSettle();
      expect(
        find.text('No contributions match these filters.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
