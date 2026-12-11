import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/mock/academic_catalog.dart';
import '../../../data/repositories/academic_repository.dart';
import '../../../shared/widgets/subject_results_dropdown.dart';

class CollegeSearchForm extends StatefulWidget {
  const CollegeSearchForm({super.key});

  @override
  State<CollegeSearchForm> createState() => _CollegeSearchFormState();
}

class _CollegeSearchFormState extends State<CollegeSearchForm> {
  final _form = GlobalKey<FormState>();
  final _branchField = GlobalKey<FormFieldState<String>>();
  final _results = OverlayPortalController();
  final _tapGroup = Object();
  String? _institution;
  String? _branch;
  int? _semester;

  void _explore() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _results.show();
  }

  void _refreshResults() {
    if (_institution != null && _branch != null && _semester != null) {
      _results.show();
    } else {
      _results.hide();
    }
  }

  DropdownButtonFormField<T> _dropdown<T>({
    Key? key,
    required String label,
    required String hint,
    required Iterable<T> values,
    required T? value,
    required ValueChanged<T?> onChanged,
    bool enabled = true,
  }) => DropdownButtonFormField<T>(
    key: key,
    initialValue: value,
    isExpanded: true,
    dropdownColor: AppColors.elevated,
    icon: const Icon(Icons.expand_more_rounded, size: 18),
    decoration: InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
    hint: Text(hint, overflow: TextOverflow.ellipsis),
    style: Theme.of(context).textTheme.bodyMedium,
    items: [
      for (final option in values)
        DropdownMenuItem(
          value: option,
          child: Text(
            option.toString(),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
    ],
    onChanged: enabled ? onChanged : null,
    validator: (selection) => enabled && selection == null ? 'Required' : null,
  );

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < AppBreakpoints.compactForm;
        final branch = _dropdown<String>(
          key: _branchField,
          label: 'Branch',
          hint: _institution == null
              ? 'Choose institution first'
              : 'Select branch',
          values: institutions[_institution] ?? const [],
          value: _branch,
          enabled: _institution != null,
          onChanged: (value) {
            setState(() => _branch = value);
            _refreshResults();
          },
        );
        final semester = _dropdown<int>(
          label: 'Semester',
          hint: 'Select semester',
          values: List.generate(8, (index) => index + 1),
          value: _semester,
          onChanged: (value) {
            setState(() => _semester = value);
            _refreshResults();
          },
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _dropdown<String>(
              label: 'Institution',
              hint: 'Select institution',
              values: institutions.keys,
              value: _institution,
              onChanged: (value) {
                if (_institution == value) return;
                setState(() {
                  _institution = value;
                  _branch = null;
                });
                _branchField.currentState?.didChange(null);
                _refreshResults();
              },
            ),
            const SizedBox(height: 17),
            if (stacked) ...[
              branch,
              const SizedBox(height: 17),
              semester,
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: branch),
                  const SizedBox(width: 10),
                  Expanded(flex: 2, child: semester),
                ],
              ),
            const SizedBox(height: 19),
            SubjectResultsDropdown(
              controller: _results,
              tapGroup: _tapGroup,
              results:
                  _institution == null || _branch == null || _semester == null
                  ? const []
                  : const AcademicRepository().browseOfferings(
                      _institution!,
                      _branch!,
                      _semester!,
                    ),
              emptyMessage: 'No subject offerings for this institution, branch and semester.',
              onDismiss: _results.hide,
              onSelect: (offering) {
                _results.hide();
                context.push('/subjects/${offering.id}');
              },
              child: OutlinedButton(
                onPressed: _explore,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  backgroundColor: AppColors.elevated,
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Row(
                  children: [
                    Expanded(child: Text('Explore subjects')),
                    SizedBox(width: 10),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
