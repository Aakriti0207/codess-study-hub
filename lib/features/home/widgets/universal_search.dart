import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class UniversalSearch extends StatefulWidget {
  const UniversalSearch({super.key});

  @override
  State<UniversalSearch> createState() => _UniversalSearchState();
}

class _UniversalSearchState extends State<UniversalSearch> {
  final _form = GlobalKey<FormState>();
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _submit([String? suggestion]) {
    if (suggestion != null) _query.text = suggestion;
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.go(
      Uri(
        path: '/search',
        queryParameters: {'q': _query.text.trim()},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
    child: Column(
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _query,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  hintText: 'Try DAA, DBMS, OS...',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a subject.'
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Search subjects',
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  fixedSize: const Size(50, 50),
                  padding: EdgeInsets.zero,
                ),
                child: const Icon(Icons.search_rounded, size: 21),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Popular',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            for (final code in ['DAA', 'DBMS', 'CN', 'OS'])
              ActionChip(
                label: Text(code, style: const TextStyle(fontSize: 11)),
                backgroundColor: AppColors.elevated,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onPressed: () => _submit(code),
              ),
          ],
        ),
      ],
    ),
  );
}
