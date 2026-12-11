import '../mock/subject_offerings.dart';
import '../models/academic_resource.dart';
import '../models/subject_offering.dart';

abstract interface class ResourceRepository {
  const factory ResourceRepository() = MockResourceRepository;

  AcademicResource? approvedById(String id);

  List<AcademicResource> approvedForOffering(
    String offeringId,
    AcademicResourceType type,
  );
}

class MockResourceRepository implements ResourceRepository {
  const MockResourceRepository();

  static final _byId = {
    for (final offering in subjectOfferings)
      for (final resource in _forOffering(offering)) resource.id: resource,
  };

  @override
  AcademicResource? approvedById(String id) {
    final resource = _byId[id];
    return resource?.approvalStatus == ResourceApprovalStatus.approved
        ? resource
        : null;
  }

  @override
  List<AcademicResource> approvedForOffering(
    String offeringId,
    AcademicResourceType type,
  ) => [
    for (final resource in _byId.values)
      if (resource.subjectOfferingId == offeringId &&
          resource.type == type &&
          resource.approvalStatus == ResourceApprovalStatus.approved)
        resource,
  ];
}

List<AcademicResource> _forOffering(SubjectOffering offering) {
  final subject = offering.subject.code;
  final isDbms = subject == 'DBMS';

  AcademicResource document(
    String slug,
    String title,
    AcademicResourceType type, {
    String? tag,
    String? unit,
    int? year,
    String? examinationType,
  }) {
    final id = '${offering.id}-$slug';
    return AcademicResource(
      id: id,
      subjectOfferingId: offering.id,
      title: title,
      type: type,
      documentReference: 'assets/pdfs/mock-example.pdf',
      approvalStatus: ResourceApprovalStatus.approved,
      unit: unit,
      examinationYear: year,
      examinationType: examinationType,
      adminTag: tag,
    );
  }

  return [
    document(
      'unit-1-notes',
      'Unit 1 Complete',
      AcademicResourceType.notes,
      tag: 'Handwritten',
      unit: 'Unit I',
    ),
    document(
      'unit-2-slides',
      isDbms
          ? 'Normalization and SQL Queries'
          : 'Unit II Concepts and Worked Examples',
      AcademicResourceType.notes,
      tag: 'PPT',
      unit: 'Unit II',
    ),
    document(
      'exam-notes',
      'Complete $subject Exam Notes',
      AcademicResourceType.notes,
      tag: 'Full Syllabus',
    ),
    document(
      'revision-notes',
      'Worked Examples and Common Mistakes to Review Before the Exam',
      AcademicResourceType.notes,
    ),
    document(
      'dec-2025-paper',
      'December 2025 Examination',
      AcademicResourceType.pyq,
      year: 2025,
      examinationType: 'End term',
      tag: 'End Term',
    ),
    document(
      'midterm-paper',
      'Mid Semester Question Paper',
      AcademicResourceType.pyq,
      year: 2025,
      examinationType: 'Mid term',
    ),
    document(
      'solved-papers',
      'Previous Year Questions with Solutions',
      AcademicResourceType.pyq,
      tag: 'Solved',
    ),
    if (offering.hasLab) ...[
      document(
        'lab-manual',
        'Complete $subject Practical File',
        AcademicResourceType.lab,
        tag: 'Lab Manual',
      ),
      document(
        'lab-experiments',
        isDbms ? 'SQL Query Experiments' : 'Measure sorting performance',
        AcademicResourceType.lab,
        tag: 'Experiments',
      ),
      document(
        'lab-viva',
        'Important Viva Questions',
        AcademicResourceType.lab,
        tag: 'Viva Questions',
      ),
    ],
  ];
}
