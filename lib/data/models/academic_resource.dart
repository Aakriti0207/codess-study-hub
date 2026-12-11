enum AcademicResourceType { notes, pyq, lab }

enum ResourceApprovalStatus { pending, approved, rejected }

class AcademicResource {
  const AcademicResource({
    required this.id,
    required this.subjectOfferingId,
    required this.title,
    required this.type,
    required this.documentReference,
    required this.approvalStatus,
    this.unit,
    this.examinationYear,
    this.examinationType,
    this.adminTag,
  });

  final String id;
  final String subjectOfferingId;
  final String title;
  final AcademicResourceType type;
  final String documentReference;
  final ResourceApprovalStatus approvalStatus;
  final String? unit;
  final int? examinationYear;
  final String? examinationType;
  final String? adminTag;

  String get fixtureFileId => '$id-pdf';
  int get fixturePageCount => 2;
}
