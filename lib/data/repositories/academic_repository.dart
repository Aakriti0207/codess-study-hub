import '../mock/academic_catalog.dart';
import '../models/subject.dart';

List<Subject> searchSubjects(String query) {
  final term = query.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  if (term.isEmpty) return const [];
  return subjects.where((subject) {
    return subject.code.toLowerCase() == term ||
        subject.title.toLowerCase().contains(term) ||
        subject.aliases.contains(term);
  }).toList();
}
