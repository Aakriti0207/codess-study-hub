import 'package:flutter/material.dart';

import '../../data/models/academic_resource.dart';
import '../../data/models/subject_offering.dart';
import '../../data/repositories/academic_repository.dart';
import '../../data/repositories/ai_repository.dart';
import '../../data/repositories/resource_repository.dart';
import '../../shared/widgets/student_page.dart';
import '../contributions/academic_selection.dart';

class AIContextDialog extends StatefulWidget {
  const AIContextDialog({super.key, required this.initial});
  final AIContext initial;

  @override
  State<AIContextDialog> createState() => _AIContextDialogState();
}

class _AIContextDialogState extends State<AIContextDialog> {
  late SubjectOffering? _course = const AcademicRepository().offeringById(
    widget.initial.courseId,
  );
  late String? _unit = widget.initial.unitId;
  late String? _fileId = widget.initial.resourceFileId;
  late int? _page = widget.initial.pageNumber;

  @override
  Widget build(BuildContext context) {
    final course = _course;
    final resources = [
      if (course != null)
        for (final type in AcademicResourceType.values)
          ...const ResourceRepository().approvedForOffering(course.id, type),
    ];
    final file = resources
        .where((item) => item.fixtureFileId == _fileId)
        .firstOrNull;
    return AlertDialog(
      title: const Text('Academic context'),
      scrollable: true,
      content: SizedBox(
        width: 490,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AcademicSelection(
              initialCourse: course,
              required: false,
              singleColumn: true,
              onCourse: (value) => setState(() {
                _course = value;
                _unit = null;
                _fileId = null;
                _page = null;
              }),
            ),
            if (course != null) ...[
              const SizedBox(height: 16),
              StudySelect(
                label: 'Syllabus unit (optional)',
                value: _unit ?? '',
                options: {
                  '': 'Any unit',
                  for (final index in course.syllabus.asMap().keys)
                    course.unitId(index): 'Unit ${index + 1}',
                },
                onChanged: (value) =>
                    setState(() => _unit = value == '' ? null : value),
              ),
              const SizedBox(height: 12),
              StudySelect(
                label: 'PDF (optional)',
                value: _fileId ?? '',
                options: {
                  '': 'No PDF',
                  for (final item in resources) item.fixtureFileId: item.title,
                },
                onChanged: (value) => setState(() {
                  _fileId = value == '' ? null : value;
                  _page = null;
                }),
              ),
            ],
            if (file != null) ...[
              const SizedBox(height: 12),
              StudySelect(
                label: 'Page (optional)',
                value: _page ?? 0,
                options: {
                  0: 'Any page',
                  for (var index = 1; index <= file.fixturePageCount; index++)
                    index: 'Page $index',
                },
                onChanged: (value) =>
                    setState(() => _page = value == 0 ? null : value),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            AIContext(
              courseId: _course?.id,
              unitId: _unit,
              resourceFileId: _fileId,
              pageNumber: _page,
            ),
          ),
          child: const Text('Apply context'),
        ),
      ],
    );
  }
}
