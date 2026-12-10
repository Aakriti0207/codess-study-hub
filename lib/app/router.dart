import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_typography.dart';
import '../features/home/screens/home_screen.dart';
import '../features/search/screens/search_screen.dart';
import '../features/subjects/screens/subject_workspace.dart';
import '../data/mock/subject_offerings.dart';
import '../shared/widgets/app_shell.dart';
import '../shared/widgets/floating_sidebar.dart';

GoRouter createRouter() => GoRouter(
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          AppShell(path: state.uri.path, child: child),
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
            final offering = subjectOfferings
                .where((item) => item.id == id)
                .firstOrNull;
            return offering == null
                ? const _Placeholder(title: 'Subject offering unavailable')
                : SubjectWorkspace(key: ValueKey(id), offering: offering);
          },
        ),
        for (final destination in navigationDestinations.skip(1))
          GoRoute(
            path: destination.path,
            builder: (context, state) => _Placeholder(title: destination.label),
          ),
        GoRoute(
          path: '/reader',
          builder: (context, state) => const _Placeholder(title: 'Reader'),
        ),
      ],
    ),
  ],
);

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: AppTypography.display.copyWith(fontSize: 50)),
        const SizedBox(height: 12),
        const Text('Coming in a future phase.'),
        TextButton(
          onPressed: () => context.go('/'),
          child: const Text('Back to discovery'),
        ),
      ],
    ),
  );
}
