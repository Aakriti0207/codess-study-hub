import '../mock/subject_offerings.dart';
import '../mock/academic_catalog.dart' as catalog;
import '../models/subject_offering.dart';

abstract interface class AcademicRepository {
  const factory AcademicRepository() = MockAcademicRepository;

  SubjectOffering? offeringById(String? id);
  List<String> get institutions;
  List<String> programmes(String institution);
  List<int> semesters(String institution, String branch);
  List<SubjectOffering> searchOfferings(String query);
  List<SubjectOffering> browseOfferings(
    String institution,
    String branch,
    int semester,
  );
}

class MockAcademicRepository implements AcademicRepository {
  const MockAcademicRepository();

  @override
  List<String> get institutions => catalog.institutions.keys.toList();

  @override
  List<String> programmes(String institution) =>
      List.of(catalog.institutions[institution] ?? const []);

  @override
  List<int> semesters(String institution, String branch) => {
    for (final offering in subjectOfferings)
      if (offering.institution == institution && offering.branch == branch)
        offering.semester,
  }.toList()..sort();

  @override
  SubjectOffering? offeringById(String? id) =>
      subjectOfferings.where((offering) => offering.id == id).firstOrNull;

  @override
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

  @override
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
}
