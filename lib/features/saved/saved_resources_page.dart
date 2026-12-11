import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/repositories/academic_repository.dart';
import '../../data/repositories/resource_repository.dart';
import '../../shared/widgets/resources/resource_grid.dart';
import '../reader/reader_path.dart';
import 'mock_auth.dart';
import 'saved_session.dart';

class SavedResourcesPage extends StatelessWidget {
  const SavedResourcesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SavedSession.of(context);
    const repository = ResourceRepository();
    final resources = session.savedIds
        .map(repository.approvedById)
        .nonNulls
        .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 44),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text.rich(
                const TextSpan(
                  text: 'Your saved ',
                  children: [
                    TextSpan(
                      text: 'resources',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
                style: AppTypography.display.copyWith(fontSize: 52),
              ),
              const SizedBox(height: 26),
              if (session.loading)
                const Center(child: CircularProgressIndicator())
              else if (session.unavailable)
                const Text('Saved resources are unavailable on this device.')
              else if (session.auth.userId == null)
                _SavedMessage(
                  title: 'Sign in to see your saved PDFs',
                  detail: 'Your demo account keeps your favourites together on this device.',
                  action: FilledButton(
                    onPressed: () => showMockLogin(context, session.auth),
                    child: const Text('Sign in or sign up'),
                  ),
                )
              else if (resources.isEmpty)
                _SavedMessage(
                  title: 'No saved resources yet',
                  detail: 'Star a PDF to find it here later.',
                  action: TextButton(
                    onPressed: () => context.go('/'),
                    child: const Text('Browse subjects'),
                  ),
                )
              else
                ResourceGrid(
                  resources: resources,
                  showStars: true,
                  details: (resource) {
                    final offering = const AcademicRepository().offeringById(
                      resource.subjectOfferingId,
                    )!;
                    return '${offering.subject.title} · ${offering.institution} · Semester ${offering.semester}';
                  },
                  onOpen: (resource) => context.go(readerPath(resource.id)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedMessage extends StatelessWidget {
  const _SavedMessage({
    required this.title,
    required this.detail,
    required this.action,
  });
  final String title;
  final String detail;
  final Widget action;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.star_outline_rounded,
            color: AppColors.accent,
            size: 30,
          ),
          const SizedBox(height: 12),
          Text(title, style: AppTypography.display.copyWith(fontSize: 32)),
          const SizedBox(height: 8),
          Text(detail, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 18),
          action,
        ],
      ),
    ),
  );
}
