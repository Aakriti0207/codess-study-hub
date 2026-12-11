import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';

import '../core/theme/app_typography.dart';
import '../data/models/subject_offering.dart';
import '../data/repositories/resource_repository.dart';
import '../features/ai/ai_assistant_page.dart';
import '../features/contributions/contribution_page.dart';
import '../features/profile/profile_page.dart';
import '../features/reader/pdf_document.dart';
import '../features/reader/reader_workspace.dart';
import '../features/saved/saved_resources_page.dart';
import '../features/home/screens/home_screen.dart';
import '../features/search/screens/search_screen.dart';
import '../features/subjects/screens/subject_workspace.dart';
import '../data/repositories/academic_repository.dart';
import '../shared/widgets/app_shell.dart';
import '../features/admin/admin_workspace.dart';
import '../features/saved/saved_session.dart';

GoRouter createRouter({PdfSource pdfSource = bundledPdf}) => GoRouter(
  routes: [
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminWorkspace(),
    ),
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
        GoRoute(
          path: '/contributions',
          builder: (_, _) => const ContributionPage(),
        ),
        GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
        GoRoute(
          path: '/ai-assistant',
          builder: (_, _) => const AIAssistantPage(),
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
            var source = pdfSource;
            if (resource.documentReference.startsWith('contribution:')) {
              final contributionId = resource.documentReference.substring(
                'contribution:'.length,
              );
              final bytes = SavedSession.maybeOf(context)?.contributions
                  .pdfBytesForContribution(contributionId);
              if (bytes == null) {
                return const _Placeholder(
                  title: 'The submitted PDF is unavailable on this device',
                  upcoming: false,
                );
              }
              source = (_) =>
                  PdfDocumentRefData(bytes, sourceName: resource.title);
            }
            return ReaderWorkspace(
              resource: resource,
              offering: offering,
              fullscreen: state.uri.queryParameters['fullscreen'] == '1',
              pdfSource: source,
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
