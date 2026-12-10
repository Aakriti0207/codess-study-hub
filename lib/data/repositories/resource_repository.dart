import '../mock/subject_offerings.dart';
import '../models/academic_resource.dart';
import '../models/subject_offering.dart';

typedef _MockDocument = ({AcademicResource resource, String preview});

class ResourceRepository {
  const ResourceRepository();

  static final _documents = {
    for (final offering in subjectOfferings)
      for (final document in _forOffering(offering))
        document.resource.documentReference: document,
  };

  List<AcademicResource> approvedForOffering(
    String offeringId,
    AcademicResourceType type,
  ) => [
    for (final document in _documents.values)
      if (document.resource.subjectOfferingId == offeringId &&
          document.resource.type == type &&
          document.resource.approvalStatus == ResourceApprovalStatus.approved)
        document.resource,
  ];

  String? previewFor(String documentReference) =>
      _documents[documentReference]?.preview;
}

List<_MockDocument> _forOffering(SubjectOffering offering) {
  final subject = offering.subject.code;
  final isDbms = subject == 'DBMS';

  _MockDocument document(
    String slug,
    String title,
    AcademicResourceType type,
    String preview, {
    String? tag,
    String? unit,
    int? year,
    String? examinationType,
  }) {
    final id = '${offering.id}-$slug';
    return (
      resource: AcademicResource(
        id: id,
        subjectOfferingId: offering.id,
        title: title,
        type: type,
        documentReference: 'mock:$id',
        approvalStatus: ResourceApprovalStatus.approved,
        unit: unit,
        examinationYear: year,
        examinationType: examinationType,
        adminTag: tag,
      ),
      preview: preview,
    );
  }

  return [
    document(
      'unit-1-notes',
      'Unit 1 Complete',
      AcademicResourceType.notes,
      offering.syllabus.first,
      tag: 'Handwritten',
      unit: 'Unit I',
    ),
    document(
      'unit-2-slides',
      isDbms
          ? 'Normalization and SQL Queries'
          : 'Unit II Concepts and Worked Examples',
      AcademicResourceType.notes,
      offering.syllabus[1],
      tag: 'PPT',
      unit: 'Unit II',
    ),
    document(
      'exam-notes',
      'Complete $subject Exam Notes',
      AcademicResourceType.notes,
      offering.syllabus.join('\n\n'),
      tag: 'Full Syllabus',
    ),
    document(
      'revision-notes',
      'Worked Examples and Common Mistakes to Review Before the Exam',
      AcademicResourceType.notes,
      'Write one worked example for each topic and annotate the steps where mistakes are most likely.',
    ),
    document(
      'dec-2025-paper',
      'December 2025 Examination',
      AcademicResourceType.pyq,
      'Practice explaining one method from each unit and justifying its use in a practical example.',
      year: 2025,
      examinationType: 'End term',
      tag: 'End Term',
    ),
    document(
      'midterm-paper',
      'Mid Semester Question Paper',
      AcademicResourceType.pyq,
      'Compare two concepts from Unit I and work through an example from Unit II.',
      year: 2025,
      examinationType: 'Mid term',
    ),
    document(
      'solved-papers',
      'Previous Year Questions with Solutions',
      AcademicResourceType.pyq,
      'Solve each practice question before checking your reasoning against the worked example.',
      tag: 'Solved',
    ),
    if (offering.hasLab) ...[
      document(
        'lab-manual',
        'Complete $subject Practical File',
        AcademicResourceType.lab,
        isDbms
            ? 'Design a relational schema, identify its keys and test the integrity constraints.'
            : 'Implement sorting and dynamic programming algorithms, and record their time complexity.',
        tag: 'Lab Manual',
      ),
      document(
        'lab-experiments',
        isDbms ? 'SQL Query Experiments' : 'Measure sorting performance',
        AcademicResourceType.lab,
        isDbms ? 'Practice joins and aggregates on a sample catalog.' : 'Compare merge sort and quicksort on sorted, reverse-sorted and randomly ordered inputs.',
        tag: 'Experiments',
      ),
      document(
        'lab-viva',
        'Important Viva Questions',
        AcademicResourceType.lab,
        isDbms
            ? 'Explain the differences between primary keys, foreign keys and unique constraints.'
            : 'Explain how input order affects quicksort and how memoization avoids repeated work.',
        tag: 'Viva Questions',
      ),
    ],
  ];
}
