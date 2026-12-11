import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_typography.dart';
import '../data/models/subject_offering.dart';
import '../data/repositories/resource_repository.dart';
import '../features/reader/pdf_document.dart';
import '../features/reader/reader_workspace.dart';
import '../features/saved/saved_resources_page.dart';
import '../features/home/screens/home_screen.dart';
import '../features/search/screens/search_screen.dart';
import '../features/subjects/screens/subject_workspace.dart';
import '../data/repositories/academic_repository.dart';
import '../shared/widgets/app_shell.dart';
import '../shared/widgets/floating_sidebar.dart';

GoRouter createRouter({PdfSource pdfSource = bundledPdf}) => GoRouter(
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(
        path: state.uri.path,
        fullscreen:
            state.uri.path.startsWith('/reader/') &&
            state.uri.queryParameters['fullscreen'] == '1',
        child: child,
      ),
      routes: [
        GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/search',
          builder: (context, state) =>
              SearchScreen(filters: state.uri.queryParameters),
        ),
        GoRoute(
          path: '/subjects/:offeringId',
          builder: (context, state) {
            final id = state.pathParameters['offeringId'];
            final offering = const AcademicRepository().offeringById(id);
            final tab =
                ResourceTab.values
                    .where(
                      (tab) => tab.name == state.uri.queryParameters['tab'],
                    )
                    .firstOrNull ??
                ResourceTab.syllabus;
            return offering == null
                ? const _Placeholder(title: 'Subject offering unavailable')
                : SubjectWorkspace(
                    key: ValueKey((id, tab)),
                    offering: offering,
                    initialTab: tab,
                  );
          },
        ),
        GoRoute(
          path: '/saved',
          builder: (context, state) => const SavedResourcesPage(),
        ),
        for (final destination
            in navigationDestinations
                .skip(1)
                .where((item) => item.path != '/saved'))
          GoRoute(
            path: destination.path,
            builder: (context, state) => _Placeholder(title: destination.label),
          ),
        GoRoute(
          path: '/reader/:resourceId',
          builder: (context, state) {
            final resource = const ResourceRepository().approvedById(
              state.pathParameters['resourceId']!,
            );
            if (resource == null) {
              return const _Placeholder(
                title: 'PDF resource unavailable',
                upcoming: false,
              );
            }
            final offering = const AcademicRepository().offeringById(
              resource.subjectOfferingId,
            )!;
            return ReaderWorkspace(
              resource: resource,
              offering: offering,
              fullscreen: state.uri.queryParameters['fullscreen'] == '1',
              pdfSource: pdfSource,
            );
          },
        ),
      ],
    ),
  ],
);

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title, this.upcoming = true});

  final bool upcoming;

  final String title;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: AppTypography.display.copyWith(fontSize: 50)),
        const SizedBox(height: 12),
        if (upcoming) const Text('Coming in a future phase.'),
        TextButton(
          onPressed: () => context.go('/'),
          child: const Text('Back to discovery'),
        ),
      ],
    ),
  );
}
