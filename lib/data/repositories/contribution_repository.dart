import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/academic_resource.dart';
import '../models/contribution.dart';
import 'academic_repository.dart';

abstract interface class ContributionRepository {
  Future<UploadTicket> createUpload(UploadRequest request);
  Future<void> uploadPdf(UploadTicket ticket, Stream<List<int>> bytes);
  Future<ContributionEntry> submit(
    SubmissionRequest request, {
    ExamDetails? exam,
  });
  Future<List<ContributionEntry>> listMine();
  Future<ContributionEntry?> getMine(String contributionId);
  Future<int> pointsMine();
  Future<List<ContributionEntry>> listForModeration();
  Future<ContributionEntry> recordReview(
    String contributionId, {
    required ContributionStatus decision,
    required String notes,
  });
  Uint8List? pdfBytesForContribution(String contributionId);
}

class MockContributionRepository implements ContributionRepository {
  MockContributionRepository(
    this._preferences,
    this._currentUser, {
    bool Function()? canModerate,
  }) : _canModerate = canModerate ?? _denyModeration;

  final Future<SharedPreferences> _preferences;
  final String? Function() _currentUser;
  final bool Function() _canModerate;
  static const _catalogue = AcademicRepository();
  static const _allKey = 'study-contributions:all';
  static const _pointsPerApproval = 10;

  final _uploads = <String, _PendingUpload>{};
  final _pdfByContributionId = <String, Uint8List>{};
  Future<void> _pending = Future.value();

  static bool _denyModeration() => false;
  String get _user =>
      _currentUser() ?? (throw StateError('Sign in to contribute.'));

  @override
  Future<UploadTicket> createUpload(UploadRequest request) async {
    final user = _user;
    if (request.mimeType != 'application/pdf' ||
        !request.fileName.toLowerCase().endsWith('.pdf') ||
        request.sizeBytes < 5 ||
        request.sizeBytes > UploadRequest.maxBytes) {
      throw const FormatException('Choose a valid PDF up to 20 MB.');
    }
    final now = DateTime.now();
    _uploads.removeWhere((_, upload) => !upload.ticket.expiresAt.isAfter(now));
    final id = const Uuid().v4();
    final ticket = UploadTicket(
      id,
      Uri.https('uploads.invalid', '/$id'),
      now.add(const Duration(minutes: 10)),
    );
    _uploads[id] = _PendingUpload(user, ticket, request);
    return ticket;
  }

  @override
  Future<void> uploadPdf(UploadTicket ticket, Stream<List<int>> bytes) async {
    final user = _user;
    final upload = _findUpload(user, ticket.uploadId);
    if (upload.ticket.uploadUrl != ticket.uploadUrl) {
      throw StateError('Invalid upload ticket.');
    }
    const signature = [37, 80, 68, 70, 45];
    var length = 0;
    final contents = BytesBuilder(copy: false);
    await for (final chunk in bytes) {
      for (
        var index = 0;
        index < chunk.length && length + index < signature.length;
        index++
      ) {
        if (chunk[index] != signature[length + index]) {
          throw const FormatException('The selected file is not a valid PDF.');
        }
      }
      length += chunk.length;
      contents.add(chunk);
      if (length > upload.request.sizeBytes) break;
    }
    if (length != upload.request.sizeBytes) {
      throw const FormatException(
        'The file size changed. Select the PDF again.',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (_user != user) throw StateError('The active session changed.');
    final completed = _findUpload(user, ticket.uploadId);
    completed.bytes = contents.takeBytes();
    completed.complete = true;
  }

  _PendingUpload _findUpload(String user, String id) {
    final upload = _uploads[id];
    if (upload == null ||
        upload.user != user ||
        !upload.ticket.expiresAt.isAfter(DateTime.now())) {
      throw StateError('The upload expired or is unavailable.');
    }
    return upload;
  }

  @override
  Future<ContributionEntry> submit(
    SubmissionRequest request, {
    ExamDetails? exam,
  }) {
    final user = _user;
    final result = _pending.then((_) async {
      final preferences = await _preferences;
      if (_user != user) throw StateError('The active session changed.');
      final entries = _readAll(preferences);
      final previous = entries
          .where(
            (item) =>
                item.contributorId == user &&
                item.request.uploadId == request.uploadId,
          )
          .firstOrNull;
      if (previous != null) return previous;
      final upload = _findUpload(user, request.uploadId);
      if (!upload.complete || upload.bytes == null) {
        throw StateError('Upload the PDF before submitting.');
      }
      final course = _catalogue.offeringById(request.courseId);
      final source = request.sourceUrl;
      if (course == null ||
          request.title.trim().isEmpty ||
          request.rightsBasis.trim().isEmpty ||
          !request.rightsDeclaration ||
          !request.unitIds.every(course.containsUnit) ||
          (request.type == AcademicResourceType.lab && !course.hasLab) ||
          (source != null &&
              (!['http', 'https'].contains(source.scheme) ||
                  source.host.isEmpty))) {
        throw const FormatException(
          'Check the course, metadata and rights declaration.',
        );
      }
      if (request.type == AcademicResourceType.pyq &&
          (exam == null ||
              exam.year < 1900 ||
              exam.year > DateTime.now().year ||
              exam.type.trim().isEmpty)) {
        throw const FormatException('Enter valid examination details.');
      }
      final entry = ContributionEntry(
        contribution: Contribution(
          id: const Uuid().v4(),
          resourceId: const Uuid().v4(),
          status: ContributionStatus.pending,
          submittedAt: DateTime.now().toUtc(),
        ),
        request: request,
        upload: upload.request,
        contributorId: user,
        exam: exam,
      );
      if (_user != user) throw StateError('The active session changed.');
      if (!await preferences.setString(
        _allKey,
        jsonEncode([entry, ...entries]),
      )) {
        throw StateError('Could not save the contribution.');
      }
      _pdfByContributionId[entry.contribution.id] = upload.bytes!;
      _uploads.remove(request.uploadId);
      return entry;
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  List<ContributionEntry> _readAll(SharedPreferences preferences) {
    final stored = preferences.getString(_allKey);
    if (stored != null) {
      return [
        for (final entry in jsonDecode(stored) as List)
          ContributionEntry.fromJson(entry as Map<String, dynamic>),
      ];
    }
    return [
      for (final key in preferences.getKeys())
        if (key.startsWith('study-contributions:') && key != _allKey)
          for (final entry in _read(preferences, key))
            entry.contributorId == null
                ? ContributionEntry(
                    contribution: entry.contribution,
                    request: entry.request,
                    upload: entry.upload,
                    contributorId: key.substring('study-contributions:'.length),
                    pointsAwarded: entry.pointsAwarded,
                    exam: entry.exam,
                  )
                : entry,
    ];
  }

  List<ContributionEntry> _read(SharedPreferences preferences, String key) {
    final stored = preferences.getString(key);
    if (stored == null) return [];
    final contributorId = key.substring('study-contributions:'.length);
    return [
      for (final item in jsonDecode(stored) as List)
        () {
          final entry = ContributionEntry.fromJson(
            item as Map<String, dynamic>,
          );
          if (entry.contributorId != null) return entry;
          return ContributionEntry(
            contribution: entry.contribution,
            request: entry.request,
            upload: entry.upload,
            contributorId: contributorId,
            pointsAwarded: entry.pointsAwarded,
            exam: entry.exam,
          );
        }(),
    ];
  }

  @override
  Future<List<ContributionEntry>> listMine() async {
    final user = _user;
    await _pending;
    final preferences = await _preferences;
    if (_user != user) throw StateError('The active session changed.');
    return [
      for (final entry in _readAll(preferences))
        if (entry.contributorId == user) entry,
    ];
  }

  @override
  Future<ContributionEntry?> getMine(String contributionId) async =>
      (await listMine())
          .where((entry) => entry.contribution.id == contributionId)
          .firstOrNull;

  @override
  Future<int> pointsMine() async {
    final user = _user;
    await _pending;
    final preferences = await _preferences;
    if (_user != user) throw StateError('The active session changed.');
    return _readAll(preferences)
        .where((entry) => entry.contributorId == user)
        .fold<int>(0, (total, entry) => total + entry.pointsAwarded);
  }

  @override
  Future<List<ContributionEntry>> listForModeration() async {
    if (!_canModerate()) {
      throw StateError('Moderator or administrator access is required.');
    }
    await _pending;
    final preferences = await _preferences;
    if (!_canModerate()) {
      throw StateError('Moderator or administrator access is required.');
    }
    final entries = _readAll(preferences);
    if (preferences.getString(_allKey) == null && entries.isNotEmpty) {
      await preferences.setString(_allKey, jsonEncode(entries));
    }
    return entries;
  }

  @override
  Future<ContributionEntry> recordReview(
    String contributionId, {
    required ContributionStatus decision,
    required String notes,
  }) {
    if (!_canModerate()) {
      throw StateError('Moderator or administrator access is required.');
    }
    if (decision != ContributionStatus.approved &&
        decision != ContributionStatus.rejected) {
      throw const FormatException('Choose approval or rejection.');
    }
    final result = _pending.then((_) async {
      final preferences = await _preferences;
      if (!_canModerate()) {
        throw StateError('Moderator or administrator access is required.');
      }
      final entries = _readAll(preferences);
      final index = entries.indexWhere(
        (entry) => entry.contribution.id == contributionId,
      );
      if (index < 0) throw StateError('Contribution not found.');
      final previous = entries[index];
      if (previous.contribution.status != ContributionStatus.pending) {
        throw StateError('This contribution has already been reviewed.');
      }
      final user = previous.contributorId;
      if (user == null) throw StateError('Contribution owner is unavailable.');
      final updated = ContributionEntry(
        contribution: Contribution(
          id: previous.contribution.id,
          resourceId: previous.contribution.resourceId,
          status: decision,
          submittedAt: previous.contribution.submittedAt,
          reviewNotes: notes.trim(),
        ),
        request: previous.request,
        upload: previous.upload,
        contributorId: user,
        pointsAwarded: decision == ContributionStatus.approved
            ? _pointsPerApproval
            : 0,
        exam: previous.exam,
      );
      entries[index] = updated;
      if (!await preferences.setString(_allKey, jsonEncode(entries))) {
        throw StateError('Could not save the moderation decision.');
      }
      return updated;
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  @override
  Uint8List? pdfBytesForContribution(String contributionId) =>
      _pdfByContributionId[contributionId];
}

class _PendingUpload {
  _PendingUpload(this.user, this.ticket, this.request);

  final String user;
  final UploadTicket ticket;
  final UploadRequest request;
  bool complete = false;
  Uint8List? bytes;
}
