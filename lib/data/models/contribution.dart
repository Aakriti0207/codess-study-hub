import 'academic_resource.dart';

enum ResourceFormat { handwritten, typed, scanned }

enum ContributionStatus { processing, pending, approved, rejected, withdrawn }

class UploadRequest {
  const UploadRequest({
    required this.fileName,
    required this.sizeBytes,
    this.mimeType = 'application/pdf',
  });

  final String fileName;
  final int sizeBytes;
  final String mimeType;

  // Prototype cap. The original schema specifies only a minimum.
  static const maxBytes = 20 * 1024 * 1024;
}

class UploadTicket {
  const UploadTicket(this.uploadId, this.uploadUrl, this.expiresAt);

  final String uploadId;
  final Uri uploadUrl;
  final DateTime expiresAt;
}

class SubmissionRequest {
  const SubmissionRequest({
    required this.uploadId,
    required this.title,
    required this.courseId,
    required this.type,
    required this.format,
    required this.rightsDeclaration,
    required this.rightsBasis,
    this.unitIds = const [],
    this.sourceUrl,
  });

  final String uploadId;
  final String title;
  final String courseId;
  final AcademicResourceType type;
  final ResourceFormat format;
  final bool rightsDeclaration;
  final String rightsBasis;
  final List<String> unitIds;
  final Uri? sourceUrl;
}

/// Proposed PYQ metadata, stored alongside the original submission fields.
class ExamDetails {
  const ExamDetails(this.year, this.type, this.isSolved);

  final int year;
  final String type;
  final bool isSolved;
}

class Contribution {
  const Contribution({
    required this.id,
    required this.resourceId,
    required this.status,
    required this.submittedAt,
    this.reviewNotes,
  });

  final String id;
  final String resourceId;
  final ContributionStatus status;
  final DateTime submittedAt;
  final String? reviewNotes;
}

/// Local join of Contribution, its proposed resource and upload metadata.
class ContributionEntry {
  const ContributionEntry({
    required this.contribution,
    required this.request,
    required this.upload,
    this.contributorId,
    this.pointsAwarded = 0,
    this.exam,
  });

  final Contribution contribution;
  final SubmissionRequest request;
  final UploadRequest upload;
  final String? contributorId;
  final int pointsAwarded;
  final ExamDetails? exam;

  Map<String, Object?> toJson() => {
    'id': contribution.id,
    'contributorId': contributorId,
    'pointsAwarded': pointsAwarded,
    'resourceId': contribution.resourceId,
    'status': contribution.status.name,
    'submittedAt': contribution.submittedAt.toIso8601String(),
    'reviewNotes': contribution.reviewNotes,
    'uploadId': request.uploadId,
    'title': request.title,
    'courseId': request.courseId,
    'type': request.type.name,
    'format': request.format.name,
    'rightsDeclaration': request.rightsDeclaration,
    'rightsBasis': request.rightsBasis,
    'unitIds': request.unitIds,
    'sourceUrl': request.sourceUrl?.toString(),
    'fileName': upload.fileName,
    'sizeBytes': upload.sizeBytes,
    if (exam case final details?)
      'exam': {
        'year': details.year,
        'type': details.type,
        'isSolved': details.isSolved,
      },
  };

  factory ContributionEntry.fromJson(Map<String, dynamic> json) {
    final exam = json['exam'] as Map<String, dynamic>?;
    final sourceUrl = json['sourceUrl'] as String?;
    return ContributionEntry(
      contribution: Contribution(
        id: json['id'] as String,
        resourceId: json['resourceId'] as String,
        status: ContributionStatus.values.byName(json['status'] as String),
        submittedAt: DateTime.parse(json['submittedAt'] as String),
        reviewNotes: json['reviewNotes'] as String?,
      ),
      contributorId: json['contributorId'] as String?,
      pointsAwarded: json['pointsAwarded'] as int? ?? 0,
      request: SubmissionRequest(
        uploadId: json['uploadId'] as String,
        title: json['title'] as String,
        courseId: json['courseId'] as String,
        type: AcademicResourceType.values.byName(json['type'] as String),
        format: ResourceFormat.values.byName(json['format'] as String),
        rightsDeclaration: json['rightsDeclaration'] as bool,
        rightsBasis: json['rightsBasis'] as String,
        unitIds: List<String>.from(json['unitIds'] as List),
        sourceUrl: sourceUrl == null ? null : Uri.parse(sourceUrl),
      ),
      upload: UploadRequest(
        fileName: json['fileName'] as String,
        sizeBytes: json['sizeBytes'] as int,
      ),
      exam: exam == null
          ? null
          : ExamDetails(
              exam['year'] as int,
              exam['type'] as String,
              exam['isSolved'] as bool,
            ),
    );
  }
}
