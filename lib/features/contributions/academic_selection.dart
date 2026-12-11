import 'package:flutter/material.dart';

import '../../data/models/subject_offering.dart';
import '../../data/repositories/academic_repository.dart';
import '../../shared/widgets/student_page.dart';

class AcademicSelection extends StatefulWidget {
  const AcademicSelection({
    super.key,
    required this.onCourse,
    this.initialCourse,
    this.required = true,
    this.singleColumn = false,
  });

  final ValueChanged<SubjectOffering?> onCourse;
  final SubjectOffering? initialCourse;
  final bool required;
  final bool singleColumn;

  @override
  State<AcademicSelection> createState() => _AcademicSelectionState();
}

class _AcademicSelectionState extends State<AcademicSelection> {
  static const _catalogue = AcademicRepository();
  late String? _institution = widget.initialCourse?.institution;
  late String? _branch = widget.initialCourse?.branch;
  late int? _semester = widget.initialCourse?.semester;
  late String? _courseId = widget.initialCourse?.id;

  List<String> get _branches =>
      _institution == null ? [] : _catalogue.programmes(_institution!);
  List<int> get _semesters =>
      _branch == null ? [] : _catalogue.semesters(_institution!, _branch!);
  List<SubjectOffering> get _courses => _semester == null
      ? []
      : _catalogue.browseOfferings(_institution!, _branch!, _semester!);

  @override
  Widget build(BuildContext context) => StudyFields(
    singleColumn: widget.singleColumn,
    children: [
      StudySelect(
        label: 'Institution',
        value: _institution,
        required: widget.required,
        options: {for (final name in _catalogue.institutions) name: name},
        onChanged: (value) {
          setState(() {
            _institution = value;
            _branch = null;
            _semester = null;
            _courseId = null;
          });
          widget.onCourse(null);
        },
      ),
      StudySelect(
        label: 'Programme / branch',
        value: _branch,
        required: widget.required,
        options: {for (final name in _branches) name: name},
        onChanged: (value) {
          setState(() {
            _branch = value;
            _semester = null;
            _courseId = null;
          });
          widget.onCourse(null);
        },
      ),
      StudySelect(
        label: 'Semester',
        value: _semester,
        required: widget.required,
        options: {
          for (final semester in _semesters) semester: 'Semester $semester',
        },
        onChanged: (value) {
          setState(() {
            _semester = value;
            _courseId = null;
          });
          widget.onCourse(null);
        },
      ),
      StudySelect(
        label: 'Course',
        value: _courseId,
        required: widget.required,
        options: {
          for (final course in _courses) course.id: course.subject.title,
        },
        onChanged: (id) {
          setState(() => _courseId = id);
          widget.onCourse(_catalogue.offeringById(id));
        },
      ),
      if (_branch != null && _semesters.isEmpty)
        const Text('The demo catalogue has no courses for this programme.'),
    ],
  );
}

class StudyFields extends StatelessWidget {
  const StudyFields({
    super.key,
    required this.children,
    this.singleColumn = false,
  });

  final List<Widget> children;
  final bool singleColumn;

  @override
  Widget build(BuildContext context) => singleColumn
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: children,
        )
      : LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth < 550
                ? constraints.maxWidth
                : (constraints.maxWidth - 16) / 2;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final child in children)
                  SizedBox(width: width, child: child),
              ],
            );
          },
        );
}
