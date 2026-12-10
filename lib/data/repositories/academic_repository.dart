import '../mock/subject_offerings.dart';
import '../models/subject_offering.dart';

List<SubjectOffering> searchOfferings(String query) {
  final term = query.toLowerCase().trim();
  if (term.isEmpty) return const [];
  final words = term.split(RegExp(r'\s+'));
  return subjectOfferings.where((offering) {
    final searchable = [
      offering.subject.title,
      offering.subject.code,
      ...offering.subject.aliases,
      offering.institution,
    ].join(' ').toLowerCase();
    return words.every(searchable.contains);
  }).toList();
}

List<SubjectOffering> browseOfferings(
  String institution,
  String branch,
  int semester,
) => subjectOfferings
    .where(
      (offering) =>
          offering.institution == institution &&
          offering.branch == branch &&
          offering.semester == semester,
    )
    .toList();
