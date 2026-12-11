import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/academic_catalog.dart';

import '../../../data/repositories/academic_repository.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key, required this.filters});

  final Map<String, String> filters;

  @override
  Widget build(BuildContext context) {
    final query = filters['q']?.trim() ?? '';
    final institution = filters['institution'];
    final branch = filters['branch'];
    final semester = int.tryParse(filters['semester'] ?? '');
    final browsing =
        institutions[institution]?.contains(branch) == true &&
        semester != null &&
        semester >= 1 &&
        semester <= 8;
    final results = query.isNotEmpty
        ? const AcademicRepository().searchOfferings(query)
        : browsing
        ? const AcademicRepository().browseOfferings(
            institution!,
            branch!,
            semester,
          )
        : const [];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Back to discovery'),
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                child: Text(
                  browsing && query.isEmpty
                      ? 'Browse subjects'
                      : 'Search results',
                  style: AppTypography.display.copyWith(fontSize: 54),
                ),
              ),
              const SizedBox(height: 12),
              if (query.isNotEmpty) Text('Results for “$query”'),
              if (browsing && query.isEmpty)
                Text('$institution · $branch · Semester $semester'),
              const SizedBox(height: 10),
              const Text(
                'Illustrative mock subjects. University curricula are unverified.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              if (results.isEmpty)
                Text(
                  query.isEmpty
                      ? (browsing
                            ? 'No mock offerings are available for these filters.'
                            : 'Choose a subject or college on the homepage.')
                      : 'No subjects matched your search.',
                ),
              for (final offering in results)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(offering.subject.title),
                  subtitle: Text(
                    '${offering.subject.code} · ${offering.institution} · '
                    '${offering.branch} · Semester ${offering.semester}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/subjects/${offering.id}'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
