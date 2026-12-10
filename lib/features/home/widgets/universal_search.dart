import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/subject_search_field.dart';

class UniversalSearch extends StatelessWidget {
  const UniversalSearch({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text(
          'Find your subject.',
          style: AppTypography.display.copyWith(fontSize: 42),
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'Search subjects across institutions.',
        style: TextStyle(color: AppColors.muted, fontSize: 13),
      ),
      const SizedBox(height: 21),
      const SubjectSearchField(homepage: true),
    ],
  );
}
