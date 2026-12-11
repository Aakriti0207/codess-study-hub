import 'subject.dart';

enum ResourceTab {
  syllabus('Syllabus'),
  notes('Notes'),
  pyqs('PYQs'),
  playlists('Playlists'),
  lab('Lab');

  const ResourceTab(this.label);
  final String label;
}

class SubjectOffering {
  const SubjectOffering({
    required this.id,
    required this.subject,
    required this.institution,
    required this.branch,
    required this.semester,
    required this.syllabus,
    this.hasLab = false,
  });

  final String id;
  final Subject subject;
  final String institution;
  final String branch;
  final int semester;
  final List<String> syllabus;
  final bool hasLab;

  String unitId(int index) => '$id-unit-${index + 1}';

  bool containsUnit(String unitId) =>
      syllabus.asMap().keys.any((index) => this.unitId(index) == unitId);
}
