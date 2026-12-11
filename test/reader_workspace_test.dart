import 'package:codess_study_hub/app/router.dart';
import 'package:codess_study_hub/core/theme/app_theme.dart';
import 'package:codess_study_hub/data/repositories/saved_resource_repository.dart';
import 'package:codess_study_hub/data/repositories/resource_repository.dart';
import 'package:codess_study_hub/data/mock/subject_offerings.dart';
import 'package:codess_study_hub/data/models/academic_resource.dart';
import 'package:codess_study_hub/features/reader/pdf_document.dart';
import 'package:codess_study_hub/features/reader/pdf_viewport.dart';
import 'package:codess_study_hub/features/reader/reader_path.dart';
import 'package:codess_study_hub/features/saved/saved_session.dart';
import 'package:codess_study_hub/features/subjects/widgets/contextual_assistant.dart';
import 'package:codess_study_hub/shared/widgets/resources/resource_tile.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _offering = 'dtu-cse-s4-dbms';
const _first = '$_offering-unit-1-notes';
const _second = '$_offering-unit-2-slides';
const _light = ValueKey('active-resource-light');

PdfDocumentRef _sample(String asset) => PdfDocumentRefDirect(
  _TestDocument(),
  key: PdfDocumentRefKey('test-document', [Object()]),
);

class _TestDocument extends Fake implements PdfDocument {
  @override
  late final pages = [
    for (var page = 1; page <= 2; page++) _TestPage(this, page),
  ];

  @override
  Stream<PdfDocumentEvent> get events => const Stream.empty();

  @override
  PdfPermissions? get permissions => null;

  @override
  Future<void> loadPagesProgressively<T>({
    PdfPageLoadingCallback<T>? onPageLoadProgress,
    T? data,
    Duration loadUnitDuration = const Duration(milliseconds: 250),
    int? startPageNumber,
  }) async {}

  @override
  Future<void> dispose() async {}
}

class _TestPage extends Fake implements PdfPage {
  _TestPage(this.document, this.pageNumber);

  @override
  final PdfDocument document;
  @override
  final int pageNumber;
  @override
  double get width => 612;
  @override
  double get height => 792;
  @override
  bool get isLoaded => true;
  @override
  PdfPageRotation get rotation => PdfPageRotation.none;

  @override
  PdfPageRenderCancellationToken createCancellationToken() =>
      _TestCancellation();

  @override
  Future<PdfPageRawText?> loadText() async => null;

  @override
  Future<List<PdfLink>> loadLinks({
    bool compact = false,
    bool enableAutoLinkDetection = true,
  }) async => [];

  @override
  Future<PdfImage?> render({
    int x = 0,
    int y = 0,
    int? width,
    int? height,
    double? fullWidth,
    double? fullHeight,
    int? backgroundColor,
    PdfPageRotation? rotationOverride,
    PdfAnnotationRenderingMode annotationRenderingMode =
        PdfAnnotationRenderingMode.annotationAndForms,
    int flags = PdfPageRenderFlags.none,
    PdfPageRenderCancellationToken? cancellationToken,
    PdfPageRenderPriority? priority,
  }) async => PdfImage.createFromBgraData(
    Uint8List.fromList([255, 255, 255, 255]),
    width: 1,
    height: 1,
  );
}

class _TestCancellation implements PdfPageRenderCancellationToken {
  @override
  bool isCanceled = false;
  @override
  void cancel() => isCanceled = true;
}

class _FailingPdf extends PdfDocumentRef {
  _FailingPdf() : super(key: PdfDocumentRefKey('test-document', [Object()]));

  @override
  bool get firstAttemptByEmptyPassword => true;
  @override
  PdfPasswordProvider? get passwordProvider => null;
  @override
  Future<PdfDocument> loadDocument(
    PdfDocumentLoaderProgressCallback progressCallback,
  ) => Future.error(const FormatException());
}

Future<GoRouter> _launch(
  WidgetTester tester,
  String location, {
  Size size = const Size(1200, 850),
  PdfSource pdfSource = _sample,
  double textScale = 1,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = createRouter(pdfSource: pdfSource)..go(location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    SavedSession(
      child: MaterialApp.router(
        theme: appTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _star(String id) => find.byKey(ValueKey('star-$id'));
Finder _row(String id) => find.byKey(ValueKey('reader-row-$id'));
String? _title(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('reader-title'))).data;

void main() {
  setUpAll(() async {
    Pdfrx.cacheDirectoryPath = '.';
    await pdfrxFlutterInitialize();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('wheel and touch scroll update page, thumbnail and AI context', (
    tester,
  ) async {
    await _launch(tester, readerPath(_first));
    await _tap(tester, find.byTooltip('Show page thumbnails'));
    final viewer = find.byType(PdfViewport);
    final controller = tester.widget<PdfViewport>(viewer).controller;
    final start = controller.currentZoom;
    for (var index = 0; index < 8; index++) {
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          kind: PointerDeviceKind.mouse,
          position: tester.getCenter(viewer),
          scrollDelta: const Offset(0, 420),
        ),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    final thumbnailSemantics = tester.widgetList<Semantics>(
      find.ancestor(
        of: find.byKey(const ValueKey('thumbnail-2')),
        matching: find.byType(Semantics),
      ),
    );
    expect(
      thumbnailSemantics.any((node) => node.properties.selected == true),
      isTrue,
    );
    expect(controller.currentZoom, closeTo(start, .01));
    expect(
      tester
          .widget<ContextualAssistant>(find.byType(ContextualAssistant))
          .pageNumber,
      2,
    );
    await _tap(tester, find.byKey(const ValueKey('thumbnail-1')));
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.drag(viewer, const Offset(0, -465));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    await _tap(tester, find.byTooltip('Jump to page'));
    await tester.enterText(find.byType(TextFormField), '1');
    await _tap(tester, find.widgetWithText(FilledButton, 'Go'));
    expect(find.text('1 / 2'), findsOneWidget);
  });

  test('every resource shares one renderable multipage PDF', () async {
    const asset = 'assets/pdfs/mock-example.pdf';
    const repository = ResourceRepository();
    final resources = [
      for (final offering in subjectOfferings)
        for (final type in AcademicResourceType.values)
          ...repository.approvedForOffering(offering.id, type),
    ];
    expect(resources, hasLength(41));
    expect(resources.map((resource) => resource.id).toSet(), hasLength(41));
    expect(resources.map((resource) => resource.documentReference).toSet(), {
      asset,
    });

    final document = await PdfDocument.openAsset(asset);
    try {
      expect(document.pages.length, greaterThan(1));
      for (final page in document.pages) {
        final image = await page.render(
          width: 64,
          height: 82,
          fullWidth: 64,
          fullHeight: 82,
        );
        expect(image, isNotNull);
        image!.dispose();
      }
    } finally {
      await document.dispose();
    }
  });

  testWidgets(
    'fit and zoom controls resize the page independently of the viewer',
    (tester) async {
      await _launch(tester, readerPath(_first));
      final viewer = find.byType(PdfViewport);
      final controller = tester.widget<PdfViewport>(viewer).controller;
      final size = tester.getSize(viewer);
      final fit = controller.currentZoom;
      expect(792 * fit, lessThanOrEqualTo(size.height + 1));
      await _tap(tester, find.byTooltip('Zoom out'));
      expect(controller.currentZoom, lessThan(fit));
      expect(controller.currentZoom * 612, lessThan(size.width * .8));
      expect(tester.getSize(viewer), size);
      expect(
        find.text('${(controller.currentZoom * 100).round()}%'),
        findsOneWidget,
      );
      await _tap(tester, find.byTooltip('Fit width'));
      expect(controller.currentZoom * 644, closeTo(size.width, 2));
      await _tap(tester, find.byTooltip('Fit page'));
      expect(controller.currentZoom, closeTo(fit, .03));
    },
  );

  testWidgets(
    'a subject tile opens its PDF and the breadcrumb returns to its category',
    (tester) async {
      final assets = <String>[];
      final router = await _launch(
        tester,
        '/subjects/$_offering?tab=notes',
        pdfSource: (asset) {
          assets.add(asset);
          return _sample(asset);
        },
      );
      await _tap(
        tester,
        find.descendant(
          of: find.byType(ResourceTile).first,
          matching: find.text('Unit 1 Complete'),
        ),
      );
      expect(
        router.routeInformationProvider.value.uri.path,
        readerPath(_first),
      );
      expect(assets, ['assets/pdfs/mock-example.pdf']);
      expect(_title(tester), 'Unit 1 Complete');
      expect(find.text('1 / 2'), findsOneWidget);
      await _tap(tester, find.widgetWithText(TextButton, 'DBMS'));
      expect(find.byType(ResourceTile), findsWidgets);
      expect(
        router.routeInformationProvider.value.uri.queryParameters['tab'],
        'notes',
      );
    },
  );

  testWidgets(
    'document switching moves the active light and updates assistant context',
    (tester) async {
      final router = await _launch(tester, readerPath(_first));
      final initial = tester.getTopLeft(find.byKey(_light)).dy;
      await _tap(tester, find.byTooltip('Open mock AI assistant'));
      await _tap(tester, find.byTooltip('Next page'));
      var assistant = tester.widget<ContextualAssistant>(
        find.byType(ContextualAssistant),
      );
      expect(assistant.pageNumber, 2);
      expect(assistant.resourceId, _first);
      await _tap(
        tester,
        find.descendant(
          of: _row(_second),
          matching: find.text('Normalization and SQL Queries'),
        ),
      );
      expect(
        router.routeInformationProvider.value.uri.path,
        readerPath(_second),
      );
      expect(_title(tester), 'Normalization and SQL Queries');
      expect(tester.getTopLeft(find.byKey(_light)).dy, greaterThan(initial));
      expect(
        tester.getTopLeft(find.byKey(_light)).dy,
        tester.getTopLeft(_row(_second)).dy + 12,
      );
      assistant = tester.widget<ContextualAssistant>(
        find.byType(ContextualAssistant),
      );
      expect(assistant.resourceId, _second);
      expect(assistant.documentTitle, _title(tester));
      expect(assistant.subject, 'Database Management Systems');
      expect(assistant.pageNumber, 1);
      expect(find.text('Explain this page'), findsOneWidget);
    },
  );

  testWidgets(
    'panel collapse releases width and fullscreen keeps the current page',
    (tester) async {
      await _launch(tester, readerPath(_first));
      final viewer = find.byType(PdfViewport);
      await _tap(tester, find.byTooltip('Show page thumbnails'));
      final thumbnails = find.byKey(const ValueKey('pdf-thumbnail-panel'));
      expect(thumbnails, findsOneWidget);
      final opened = tester.getSize(viewer).width;
      await _tap(tester, find.byTooltip('Hide resources'));
      expect(_row(_first), findsNothing);
      expect(tester.getSize(viewer).width, greaterThan(opened));
      await _tap(tester, find.byTooltip('Show resources'));
      expect(_row(_first), findsOneWidget);
      expect(tester.getSize(viewer).width, opened);
      expect(thumbnails, findsOneWidget);
      await _tap(tester, find.byTooltip('Hide page thumbnails'));
      expect(thumbnails, findsNothing);
      expect(_row(_first), findsOneWidget);
      await _tap(tester, find.byTooltip('Next page'));
      await _tap(tester, find.byTooltip('Fullscreen'));
      expect(find.byTooltip('Saved Resources'), findsNothing);
      expect(find.text('2 / 2'), findsOneWidget);
      await _tap(tester, find.byTooltip('Exit fullscreen'));
      expect(find.text('2 / 2'), findsOneWidget);
      expect(_row(_first), findsOneWidget);
    },
  );

  testWidgets(
    'guest cancellation and demo sign-in preserve document, page and zoom',
    (tester) async {
      final router = await _launch(tester, readerPath(_first));
      await _tap(tester, find.byTooltip('Next page'));
      final controller = tester
          .widget<PdfViewport>(find.byType(PdfViewport))
          .controller;
      final initialZoom = controller.currentZoom;
      await _tap(tester, find.byTooltip('Zoom in'));
      final zoom = controller.currentZoom;
      expect(zoom, greaterThan(initialZoom));
      await _tap(tester, _star(_second));
      expect(find.text('Sign in or create an account'), findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(tester.widget<IconButton>(_star(_second)).isSelected, false);
      await _tap(tester, _star(_second));
      await _tap(tester, find.text('Continue as demo student'));
      expect(
        router.routeInformationProvider.value.uri.path,
        readerPath(_first),
      );
      expect(_title(tester), 'Unit 1 Complete');
      expect(find.text('2 / 2'), findsOneWidget);
      expect(controller.currentZoom, zoom);
      expect(tester.widget<IconButton>(_star(_second)).isSelected, true);
      await _tap(tester, _star(_first));
      expect(tester.widget<IconButton>(_star(_first)).isSelected, true);
      expect(_title(tester), 'Unit 1 Complete');
    },
  );

  testWidgets(
    'Saved Resources gates guests, shares star state, restores and removes PDFs',
    (tester) async {
      final router = await _launch(tester, '/saved');
      expect(find.text('Sign in to see your saved PDFs'), findsOneWidget);
      await _tap(tester, find.text('Sign in or sign up'));
      await _tap(tester, find.text('Continue as demo student'));
      expect(find.text('No saved resources yet'), findsOneWidget);
      router.go(readerPath(_first));
      await tester.pumpAndSettle();
      await _tap(tester, _star(_second));
      await _tap(tester, find.byTooltip('Saved Resources'));
      expect(find.byType(ResourceTile), findsOneWidget);
      expect(
        find.textContaining('Database Management Systems · DTU'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Normalization and SQL Queries'));
      expect(_title(tester), 'Normalization and SQL Queries');
      expect(tester.widget<IconButton>(_star(_second)).isSelected, true);

      await tester.pumpWidget(const SizedBox.shrink());
      await _launch(tester, '/saved');
      expect(find.byType(ResourceTile), findsOneWidget);
      await _tap(tester, _star(_second));
      expect(find.text('No saved resources yet'), findsOneWidget);
    },
  );

  for (final size in [const Size(320, 640), const Size(640, 320)]) {
    testWidgets('reader and dismissible drawer fit $size with enlarged text', (
      tester,
    ) async {
      final router = await _launch(
        tester,
        readerPath(_first),
        size: size,
        textScale: 1.5,
      );
      expect(_row(_first), findsNothing);
      await _tap(tester, find.byTooltip('Show resources'));
      expect(_row(_first), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_row(_first), findsNothing);
      await _tap(tester, find.byTooltip('Show resources'));
      await _tap(
        tester,
        find.descendant(
          of: _row(_second),
          matching: find.text('Normalization and SQL Queries'),
        ),
      );
      expect(
        router.routeInformationProvider.value.uri.path,
        readerPath(_second),
      );
      expect(_row(_first), findsNothing);
    });
  }

  testWidgets('missing resource and rendering failure provide recovery', (
    tester,
  ) async {
    var fail = true;
    final router = await _launch(
      tester,
      '/reader/missing',
      pdfSource: (asset) => fail ? _FailingPdf() : _sample(asset),
    );
    expect(find.text('PDF resource unavailable'), findsOneWidget);
    router.go(readerPath(_first));
    await tester.pumpAndSettle();
    expect(find.text('This PDF could not be loaded.'), findsOneWidget);
    fail = false;
    await _tap(tester, find.text('Try again'));
    expect(find.text('1 / 2'), findsOneWidget);
  });

  test(
    'saved resource writes are serialized and isolated per mock identity',
    () async {
      final preferences = SharedPreferences.getInstance();
      final repo = MockSavedResourceRepository(preferences);
      addTearDown(repo.dispose);
      await Future.wait([
        repo.save('a', _first),
        repo.save('a', _second),
        repo.save('a', _first),
      ]);
      final reopened = MockSavedResourceRepository(preferences);
      addTearDown(reopened.dispose);
      expect(await reopened.read('a'), {_first, _second});
      expect(await reopened.read('b'), isEmpty);
    },
  );
}
