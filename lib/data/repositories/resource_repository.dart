import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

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
  List<AcademicResource> get allResources;
  Future<void> restore(Future<SharedPreferences> preferences);
  Future<void> addApprovedContribution(AcademicResource resource);
  Future<void> removeContribution(String resourceId);
  Future<void> updateResource(AcademicResource resource);
}

class MockResourceRepository implements ResourceRepository {
  const MockResourceRepository();

  static const _stateKey = 'study-admin-resource-state';
  static Future<SharedPreferences>? _preferencesFuture;
  static final _fixtures = {
    for (final offering in subjectOfferings)
      for (final resource in _forOffering(offering)) resource.id: resource,
  };
  static final _byId = Map<String, AcademicResource>.of(_fixtures);
  static final _modifiedIds = <String>{};

  @override
  AcademicResource? approvedById(String id) {
    final resource = _byId[id];
    return resource?.approvalStatus == ResourceApprovalStatus.approved &&
            resource?.publicationStatus == ResourcePublicationStatus.published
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
          resource.approvalStatus == ResourceApprovalStatus.approved &&
          resource.publicationStatus == ResourcePublicationStatus.published)
        resource,
  ];

  @override
  List<AcademicResource> get allResources => List.unmodifiable(_byId.values);

  @override
  Future<void> restore(Future<SharedPreferences> preferencesFuture) async {
    _preferencesFuture = preferencesFuture;
    final preferences = await preferencesFuture;
    _byId
      ..clear()
      ..addAll(_fixtures);
    _modifiedIds.clear();
    final stored = preferences.getString(_stateKey);
    if (stored == null) return;
    final resources = jsonDecode(stored) as List<dynamic>;
    for (final json in resources) {
      final resource = _resourceFromJson(json as Map<String, dynamic>);
      _byId[resource.id] = resource;
      _modifiedIds.add(resource.id);
    }
  }

  @override
  Future<void> addApprovedContribution(AcademicResource resource) async {
    if (_byId.containsKey(resource.id)) {
      throw StateError('A resource with this ID already exists.');
    }
    if (resource.approvalStatus != ResourceApprovalStatus.approved ||
        resource.publicationStatus != ResourcePublicationStatus.published) {
      throw StateError('Only approved published contributions can be added.');
    }
    _byId[resource.id] = resource;
    _modifiedIds.add(resource.id);
    try {
      await _persist();
    } catch (_) {
      _byId.remove(resource.id);
      _modifiedIds.remove(resource.id);
      rethrow;
    }
  }

  @override
  Future<void> removeContribution(String resourceId) async {
    final resource = _byId[resourceId];
    if (resource == null ||
        !resource.documentReference.startsWith('contribution:')) {
      throw StateError('Only a submitted contribution can be rolled back.');
    }
    _byId.remove(resourceId);
    final wasModified = _modifiedIds.remove(resourceId);
    try {
      await _persist();
    } catch (_) {
      _byId[resourceId] = resource;
      if (wasModified) _modifiedIds.add(resourceId);
      rethrow;
    }
  }

  @override
  Future<void> updateResource(AcademicResource resource) async {
    final previous = _byId[resource.id];
    if (previous == null) throw StateError('Resource not found.');
    _byId[resource.id] = resource;
    _modifiedIds.add(resource.id);
    try {
      await _persist();
    } catch (_) {
      _byId[resource.id] = previous;
      if (_fixtures.containsKey(resource.id) &&
          !_isModified(previous, _fixtures[resource.id]!)) {
        _modifiedIds.remove(resource.id);
      }
      rethrow;
    }
  }

  bool _isModified(AcademicResource resource, AcademicResource fixture) =>
      resource.publicationStatus != fixture.publicationStatus ||
      resource.adminTag != fixture.adminTag;

  Future<void> _persist() async {
    final preferencesFuture = _preferencesFuture;
    if (preferencesFuture == null) {
      throw StateError('The resource repository has not been initialized.');
    }
    final preferences = await preferencesFuture;
    final state = [
      for (final id in _modifiedIds)
        if (_byId[id] case final resource?) _resourceToJson(resource),
    ];
    if (!await preferences.setString(_stateKey, jsonEncode(state))) {
      throw StateError('Could not save resource management changes.');
    }
  }

  Map<String, Object?> _resourceToJson(AcademicResource resource) => {
    'id': resource.id,
    'subjectOfferingId': resource.subjectOfferingId,
    'title': resource.title,
    'type': resource.type.name,
    'documentReference': resource.documentReference,
    'approvalStatus': resource.approvalStatus.name,
    'publicationStatus': resource.publicationStatus.name,
    'format': resource.format,
    'unit': resource.unit,
    'examinationYear': resource.examinationYear,
    'examinationType': resource.examinationType,
    'adminTag': resource.adminTag,
    'isSolved': resource.isSolved,
  };

  AcademicResource _resourceFromJson(Map<String, dynamic> json) =>
      AcademicResource(
        id: json['id'] as String,
        subjectOfferingId: json['subjectOfferingId'] as String,
        title: json['title'] as String,
        type: AcademicResourceType.values.byName(json['type'] as String),
        documentReference: json['documentReference'] as String,
        approvalStatus: ResourceApprovalStatus.values.byName(
          json['approvalStatus'] as String,
        ),
        publicationStatus: ResourcePublicationStatus.values.byName(
          json['publicationStatus'] as String,
        ),
        format: json['format'] as String? ?? 'typed',
        unit: json['unit'] as String?,
        examinationYear: json['examinationYear'] as int?,
        examinationType: json['examinationType'] as String?,
        adminTag: json['adminTag'] as String?,
        isSolved: json['isSolved'] as bool?,
      );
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
