import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:uuid/uuid.dart';

import '../models/academic_resource.dart';
import '../models/contribution.dart';
import '../models/subject_offering.dart';
import 'academic_repository.dart';
import 'contribution_repository.dart';
import 'resource_repository.dart';

enum ReportStatus { unresolved, resolved, dismissed }

class ResourceReport {
  const ResourceReport({
    required this.id,
    required this.resourceId,
    required this.reason,
    required this.description,
    required this.status,
    required this.submittedAt,
    this.notes,
  });

  final String id;
  final String resourceId;
  final String reason;
  final String description;
  final ReportStatus status;
  final DateTime submittedAt;
  final String? notes;

  ResourceReport resolve(ReportStatus nextStatus, String moderatorNotes) =>
      ResourceReport(
        id: id,
        resourceId: resourceId,
        reason: reason,
        description: description,
        status: nextStatus,
        submittedAt: submittedAt,
        notes: moderatorNotes.trim(),
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'resourceId': resourceId,
    'reason': reason,
    'description': description,
    'status': status.name,
    'submittedAt': submittedAt.toIso8601String(),
    'notes': notes,
  };

  factory ResourceReport.fromJson(Map<String, dynamic> json) => ResourceReport(
    id: json['id'] as String,
    resourceId: json['resourceId'] as String,
    reason: json['reason'] as String,
    description: json['description'] as String,
    status: ReportStatus.values.byName(json['status'] as String),
    submittedAt: DateTime.parse(json['submittedAt'] as String),
    notes: json['notes'] as String?,
  );
}

class AdminOverview {
  const AdminOverview({
    required this.pendingContributions,
    required this.approvedContributions,
    required this.rejectedContributions,
    required this.publishedResources,
    required this.unresolvedReports,
    required this.recentContributions,
  });

  final int pendingContributions;
  final int approvedContributions;
  final int rejectedContributions;
  final int publishedResources;
  final int unresolvedReports;
  final List<ContributionEntry> recentContributions;
}

class MockAdminRepository {
  MockAdminRepository({
    required this.preferences,
    required this.contributions,
    required this.canModerate,
    required this.canAdminister,
    this.resources = const ResourceRepository(),
  });

  static const _reportsKey = 'study-resource-reports';

  final Future<SharedPreferences> preferences;
  final ContributionRepository contributions;
  final bool Function() canModerate;
  final bool Function() canAdminister;
  final ResourceRepository resources;
  Future<void> _pendingReportWrite = Future.value();

  void _requireModerator() {
    if (!canModerate()) {
      throw StateError('Moderator or administrator access is required.');
    }
  }

  void _requireAdministrator() {
    if (!canAdminister()) {
      throw StateError('Administrator access is required.');
    }
  }

  Future<List<ContributionEntry>> listContributions() {
    _requireModerator();
    return contributions.listForModeration();
  }

  Future<AdminOverview> overview() async {
    _requireModerator();
    final entries = await contributions.listForModeration();
    final reports = await listReports();
    final allResources = resources.allResources;
    return AdminOverview(
      pendingContributions: entries
          .where(
            (entry) => entry.contribution.status == ContributionStatus.pending,
          )
          .length,
      approvedContributions: entries
          .where(
            (entry) => entry.contribution.status == ContributionStatus.approved,
          )
          .length,
      rejectedContributions: entries
          .where(
            (entry) => entry.contribution.status == ContributionStatus.rejected,
          )
          .length,
      publishedResources: allResources
          .where(
            (resource) =>
                resource.approvalStatus == ResourceApprovalStatus.approved &&
                resource.publicationStatus ==
                    ResourcePublicationStatus.published,
          )
          .length,
      unresolvedReports: reports
          .where((report) => report.status == ReportStatus.unresolved)
          .length,
      recentContributions:
          (entries.toList()..sort(
                (a, b) => b.contribution.submittedAt.compareTo(
                  a.contribution.submittedAt,
                ),
              ))
              .take(5)
              .toList(),
    );
  }

  Future<ContributionEntry> reviewContribution(
    String contributionId, {
    required ContributionStatus decision,
    required String notes,
  }) async {
    _requireModerator();
    if (decision != ContributionStatus.approved &&
        decision != ContributionStatus.rejected) {
      throw const FormatException('Choose approval or rejection.');
    }
    final entries = await contributions.listForModeration();
    final entry = entries
        .where((item) => item.contribution.id == contributionId)
        .firstOrNull;
    if (entry == null) throw StateError('Contribution not found.');
    if (entry.contribution.status != ContributionStatus.pending) {
      throw StateError('This contribution has already been reviewed.');
    }

    AcademicResource? resource;
    if (decision == ContributionStatus.approved) {
      final bytes = contributions.pdfBytesForContribution(contributionId);
      final offering = const AcademicRepository().offeringById(
        entry.request.courseId,
      );
      if (bytes == null ||
          bytes.length != entry.upload.sizeBytes ||
          bytes.length < 5 ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-' ||
          !entry.upload.fileName.toLowerCase().endsWith('.pdf')) {
        throw StateError(
          'The uploaded PDF is unavailable or invalid. Approval is blocked.',
        );
      }
      final document = await PdfDocument.openData(
        bytes,
        sourceName: entry.upload.fileName,
        useProgressiveLoading: false,
      );
      try {
        if (document.pages.isEmpty) {
          throw StateError('The uploaded PDF contains no readable pages.');
        }
      } finally {
        await document.dispose();
      }
      if (offering == null ||
          entry.request.title.trim().isEmpty ||
          !entry.request.rightsDeclaration ||
          entry.request.rightsBasis.trim().isEmpty ||
          !entry.request.unitIds.every(offering.containsUnit) ||
          (entry.request.type == AcademicResourceType.lab &&
              !offering.hasLab) ||
          (entry.request.type == AcademicResourceType.pyq &&
              (entry.exam == null ||
                  entry.exam!.year < 1900 ||
                  entry.exam!.year > DateTime.now().year ||
                  entry.exam!.type.trim().isEmpty))) {
        throw StateError('The submitted metadata failed validation.');
      }
      if (resources.allResources.any(
        (item) => item.id == entry.contribution.resourceId,
      )) {
        throw StateError('This contribution already has a resource.');
      }
      final unitIndex = entry.request.unitIds.isEmpty
          ? null
          : offering.syllabus.asMap().keys.firstWhere(
              (index) => offering.unitId(index) == entry.request.unitIds.first,
            );
      resource = AcademicResource(
        id: entry.contribution.resourceId,
        subjectOfferingId: offering.id,
        title: entry.request.title.trim(),
        type: entry.request.type,
        documentReference: 'contribution:$contributionId',
        approvalStatus: ResourceApprovalStatus.approved,
        publicationStatus: ResourcePublicationStatus.published,
        format: entry.request.format.name,
        unit: unitIndex == null ? null : 'Unit ${unitIndex + 1}',
        examinationYear: entry.exam?.year,
        examinationType: entry.exam?.type,
        isSolved: entry.exam?.isSolved,
      );
    }

    if (resource != null) {
      await resources.addApprovedContribution(resource);
    }
    try {
      return await contributions.recordReview(
        contributionId,
        decision: decision,
        notes: notes,
      );
    } catch (_) {
      if (resource != null) {
        await resources.removeContribution(resource.id);
      }
      rethrow;
    }
  }

  List<AcademicResource> listResources() {
    _requireModerator();
    return resources.allResources;
  }

  Future<AcademicResource> updatePublication(
    String resourceId,
    ResourcePublicationStatus status,
  ) async {
    _requireModerator();
    final resource = resources.allResources
        .where((item) => item.id == resourceId)
        .firstOrNull;
    if (resource == null ||
        resource.approvalStatus != ResourceApprovalStatus.approved) {
      throw StateError('Only validated resources can be published.');
    }
    final updated = resource.withPublicationStatus(status);
    await resources.updateResource(updated);
    return updated;
  }

  Future<AcademicResource> setAdminTag(String resourceId, String? value) async {
    _requireAdministrator();
    final tag = value?.trim();
    if (value != null && (tag!.isEmpty || tag.length > 40)) {
      throw const FormatException(
        'Display tags must contain 1 to 40 trimmed characters.',
      );
    }
    final resource = resources.allResources
        .where((item) => item.id == resourceId)
        .firstOrNull;
    if (resource == null) throw StateError('Resource not found.');
    final updated = resource.withAdminTag(tag);
    await resources.updateResource(updated);
    return updated;
  }

  Future<List<ResourceReport>> listReports() async {
    _requireModerator();
    await _pendingReportWrite;
    final preferences = await this.preferences;
    _requireModerator();
    final stored = preferences.getString(_reportsKey);
    if (stored == null) return [];
    return [
      for (final item in jsonDecode(stored) as List)
        ResourceReport.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> reportResource(
    String resourceId, {
    required String reason,
    required String description,
    String? email,
  }) {
    if (resources.approvedById(resourceId) == null) {
      throw StateError('Only published resources can be reported.');
    }
    const reasons = {'copyright', 'incorrect_mapping', 'duplicate', 'other'};
    if (!reasons.contains(reason) ||
        description.trim().isEmpty ||
        (email != null &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email))) {
      throw const FormatException('Enter a valid reason and description.');
    }
    final result = _pendingReportWrite.then((_) async {
      final preferences = await this.preferences;
      final reports = _readReports(preferences);
      reports.insert(
        0,
        ResourceReport(
          id: const Uuid().v4(),
          resourceId: resourceId,
          reason: reason,
          description: description.trim(),
          status: ReportStatus.unresolved,
          submittedAt: DateTime.now().toUtc(),
        ),
      );
      if (!await preferences.setString(
        _reportsKey,
        jsonEncode(reports.map((report) => report.toJson()).toList()),
      )) {
        throw StateError('Could not submit the resource report.');
      }
    });
    _pendingReportWrite = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<ResourceReport> resolveReport(
    String reportId, {
    required ReportStatus status,
    required String notes,
  }) {
    _requireModerator();
    if (status == ReportStatus.unresolved) {
      throw const FormatException('Choose resolved or dismissed.');
    }
    final result = _pendingReportWrite.then((_) async {
      final preferences = await this.preferences;
      _requireModerator();
      final reports = _readReports(preferences);
      final index = reports.indexWhere((report) => report.id == reportId);
      if (index < 0) throw StateError('Report not found.');
      if (reports[index].status != ReportStatus.unresolved) {
        throw StateError('This report has already been resolved.');
      }
      final updated = reports[index].resolve(status, notes);
      reports[index] = updated;
      if (!await preferences.setString(
        _reportsKey,
        jsonEncode(reports.map((report) => report.toJson()).toList()),
      )) {
        throw StateError('Could not save the report resolution.');
      }
      return updated;
    });
    _pendingReportWrite = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  List<ResourceReport> _readReports(SharedPreferences preferences) {
    final stored = preferences.getString(_reportsKey);
    if (stored == null) return [];
    return [
      for (final item in jsonDecode(stored) as List)
        ResourceReport.fromJson(item as Map<String, dynamic>),
    ];
  }

  AcademicRepository get catalogue => const AcademicRepository();
  List<SubjectOffering> get offerings {
    _requireAdministrator();
    final academic = const AcademicRepository();
    return [
      for (final institution in academic.institutions)
        for (final programme in academic.programmes(institution))
          for (final semester in academic.semesters(institution, programme))
            ...academic.browseOfferings(institution, programme, semester),
    ];
  }
}
