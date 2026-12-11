import 'dart:convert';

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
}

class MockContributionRepository implements ContributionRepository {
  MockContributionRepository(this._preferences, this._currentUser);

  final Future<SharedPreferences> _preferences;
  final String? Function() _currentUser;
  static const _catalogue = AcademicRepository();
  final _uploads = <String, _PendingUpload>{};
  Future<void> _pending = Future.value();

  String get _user =>
      _currentUser() ?? (throw StateError('Sign in to contribute.'));

  static String _key(String user) => 'study-contributions:$user';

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
      if (length > upload.request.sizeBytes) break;
    }
    if (length != upload.request.sizeBytes) {
      throw const FormatException(
        'The file size changed. Select the PDF again.',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (_user != user) throw StateError('The active session changed.');
    _findUpload(user, ticket.uploadId).complete = true;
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
      final entries = _read(preferences, user);
      final previous = entries
          .where((item) => item.request.uploadId == request.uploadId)
          .firstOrNull;
      if (previous != null) return previous;
      final upload = _findUpload(user, request.uploadId);
      if (!upload.complete) {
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
        exam: exam,
      );
      if (!await preferences.setString(
        _key(user),
        jsonEncode([entry, ...entries]),
      )) {
        throw StateError('Could not save the contribution.');
      }
      _uploads.remove(request.uploadId);
      return entry;
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  List<ContributionEntry> _read(SharedPreferences preferences, String user) {
    final stored = preferences.getString(_key(user));
    if (stored == null) return [];
    return [
      for (final entry in jsonDecode(stored) as List)
        ContributionEntry.fromJson(entry as Map<String, dynamic>),
    ];
  }

  @override
  Future<List<ContributionEntry>> listMine() async {
    final user = _user;
    await _pending;
    final preferences = await _preferences;
    if (_user != user) throw StateError('The active session changed.');
    return _read(preferences, user);
  }

  @override
  Future<ContributionEntry?> getMine(String contributionId) async =>
      (await listMine())
          .where((entry) => entry.contribution.id == contributionId)
          .firstOrNull;

  @override
  Future<int> pointsMine() async {
    final user = _user;
    final preferences = await _preferences;
    if (_user != user) throw StateError('The active session changed.');
    // Keyed by contribution ID so future moderation can award points once.
    final stored = preferences.getString('study-contribution-points:$user');
    if (stored == null) return 0;
    final awards = jsonDecode(stored) as Map<String, dynamic>;
    return awards.values.cast<int>().fold<int>(
      0,
      (total, points) => total + points,
    );
  }
}

class _PendingUpload {
  _PendingUpload(this.user, this.ticket, this.request);

  final String user;
  final UploadTicket ticket;
  final UploadRequest request;
  bool complete = false;
}
