enum AcademicResourceType { notes, pyq, lab }

enum ResourceApprovalStatus { pending, approved, rejected }

enum ResourcePublicationStatus { published, unpublished }

class AcademicResource {
  const AcademicResource({
    required this.id,
    required this.subjectOfferingId,
    required this.title,
    required this.type,
    required this.documentReference,
    required this.approvalStatus,
    this.publicationStatus = ResourcePublicationStatus.published,
    this.format = 'typed',
    this.unit,
    this.examinationYear,
    this.examinationType,
    this.adminTag,
    this.isSolved,
  });

  final String id;
  final String subjectOfferingId;
  final String title;
  final AcademicResourceType type;
  final String documentReference;
  final ResourceApprovalStatus approvalStatus;
  final ResourcePublicationStatus publicationStatus;
  final String format;
  final String? unit;
  final int? examinationYear;
  final String? examinationType;
  final String? adminTag;
  final bool? isSolved;

  String get fixtureFileId => '$id-pdf';
  int get fixturePageCount => 2;

  AcademicResource withAdminTag(String? value) => AcademicResource(
    id: id,
    subjectOfferingId: subjectOfferingId,
    title: title,
    type: type,
    documentReference: documentReference,
    approvalStatus: approvalStatus,
    publicationStatus: publicationStatus,
    format: format,
    unit: unit,
    examinationYear: examinationYear,
    examinationType: examinationType,
    adminTag: value,
    isSolved: isSolved,
  );

  AcademicResource withPublicationStatus(ResourcePublicationStatus value) =>
      AcademicResource(
        id: id,
        subjectOfferingId: subjectOfferingId,
        title: title,
        type: type,
        documentReference: documentReference,
        approvalStatus: approvalStatus,
        publicationStatus: value,
        format: format,
        unit: unit,
        examinationYear: examinationYear,
        examinationType: examinationType,
        adminTag: adminTag,
        isSolved: isSolved,
      );
}
