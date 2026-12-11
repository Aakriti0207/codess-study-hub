import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/academic_resource.dart';
import 'academic_repository.dart';
import 'resource_repository.dart';

enum AIAction {
  explainPage,
  summarizePdf,
  revisionNotes,
  practiceQuestions,
  studyPlan,
  ask,
}

enum AIJobStatus { queued, running, completed, failed }

class AIContext {
  const AIContext({
    this.courseId,
    this.unitId,
    this.resourceFileId,
    this.pageNumber,
  });

  final String? courseId;
  final String? unitId;
  final String? resourceFileId;
  final int? pageNumber;
}

class AIRequest {
  const AIRequest({
    required this.prompt,
    required this.action,
    this.context = const AIContext(),
    this.sessionId,
  });

  final String prompt;
  final AIAction action;
  final AIContext context;
  final String? sessionId;
}

class AIJob {
  const AIJob(this.id, this.sessionId, this.status, {this.answer});

  final String id;
  final String sessionId;
  final AIJobStatus status;
  final String? answer;
}

abstract interface class AIRepository {
  AIJob request(AIRequest request);
  AIJob? getJob(String requestId);
  void deleteSession(String sessionId);
}

class MockAIRepository implements AIRepository {
  MockAIRepository(this._currentUser);

  final String? Function() _currentUser;
  final _jobs = <String, _MockJob>{};
  final _sessions = <String, String>{};
  final _conversations = <String, ChatConversation>{};

  String get _user =>
      _currentUser() ?? (throw StateError('Sign in to use the assistant.'));

  /// A local demonstration used by the floating UI before authentication.
  static String preview(String context) =>
      'Mock reply · This demo recorded your prompt for $context.';

  @override
  AIJob request(AIRequest request) {
    final user = _user;
    final prompt = request.prompt.trim();
    if (prompt.isEmpty || prompt.length > 4000) {
      throw const FormatException('Enter a message up to 4,000 characters.');
    }
    final academic = request.context;
    final course = const AcademicRepository().offeringById(academic.courseId);
    if ((academic.courseId != null && course == null) ||
        (academic.unitId != null &&
            course?.containsUnit(academic.unitId!) != true)) {
      throw const FormatException('Choose a unit belonging to your course.');
    }
    AcademicResource? file;
    if (academic.resourceFileId != null && course != null) {
      const resources = ResourceRepository();
      for (final type in AcademicResourceType.values) {
        file = resources
            .approvedForOffering(course.id, type)
            .where((item) => item.fixtureFileId == academic.resourceFileId)
            .firstOrNull;
        if (file != null) break;
      }
    }
    final page = academic.pageNumber;
    if ((academic.resourceFileId != null && file == null) ||
        (page != null &&
            (file == null || page < 1 || page > file.fixturePageCount)) ||
        (request.action == AIAction.explainPage && page == null) ||
        (request.action == AIAction.summarizePdf && file == null) ||
        (course == null && request.action == AIAction.revisionNotes)) {
      throw const FormatException(
        'Choose the course, PDF or page required for this action.',
      );
    }
    final sessionId = request.sessionId ?? _newSession(user);
    if (_sessions[sessionId] != user) {
      throw StateError('Conversation unavailable.');
    }
    final id = const Uuid().v4();
    final topic = course?.subject.title ?? 'your subject';
    final note = switch (request.action) {
      AIAction.studyPlan =>
        'Pick one topic from $topic. Spend 15 minutes recalling it, then work one example and review your mistakes.',
      AIAction.practiceQuestions =>
        'Try this practice format for $topic. Define one term, explain it in your own words, then give an example from memory.',
      AIAction.explainPage || AIAction.summarizePdf => 'PDF context selected. This simulation uses the file and page selection only. Paste a short passage if you want to rehearse explaining it in your own words.',
      AIAction.revisionNotes =>
        'Make a revision outline for $topic with a definition, a worked example and a question to revisit.',
      AIAction.ask => 'Try breaking your question into what you know, what you need to find, and the first step you can check.',
    };
    _jobs[id] = _MockJob(user, sessionId, 'Mock reply · $note');
    return AIJob(id, sessionId, AIJobStatus.queued);
  }

  @override
  AIJob? getJob(String requestId) {
    final user = _user;
    final job = _jobs[requestId];
    if (job == null || job.user != user) return null;
    return AIJob(
      requestId,
      job.sessionId,
      job.status,
      answer: job.status == AIJobStatus.completed ? job.answer : null,
    );
  }

  String _newSession(String user) {
    final id = const Uuid().v4();
    _sessions[id] = user;
    return id;
  }

  @override
  void deleteSession(String sessionId) {
    if (_sessions[sessionId] != _user) return;
    _sessions.remove(sessionId);
    _conversations.remove(sessionId);
    _jobs.removeWhere((_, job) {
      if (job.sessionId != sessionId) return false;
      job.dispose();
      return true;
    });
  }

  List<ChatConversation> get conversations {
    final user = _user;
    return _conversations.entries
        .where((entry) => _sessions[entry.key] == user)
        .map((entry) => entry.value)
        .toList()
        .reversed
        .toList();
  }

  ChatConversation startConversation() {
    final id = _newSession(_user);
    return _conversations[id] = ChatConversation(id);
  }

  void dispose() {
    for (final job in _jobs.values) {
      job.dispose();
    }
  }
}

class _MockJob {
  _MockJob(this.user, this.sessionId, this.answer) {
    _start = Timer(
      const Duration(milliseconds: 150),
      () => status = AIJobStatus.running,
    );
    _complete = Timer(
      const Duration(milliseconds: 480),
      () => status = AIJobStatus.completed,
    );
  }

  final String user;
  final String sessionId;
  final String answer;
  AIJobStatus status = AIJobStatus.queued;
  late final Timer _start;
  late final Timer _complete;

  void dispose() {
    _start.cancel();
    _complete.cancel();
  }
}

class ChatConversation {
  ChatConversation(this.id);

  final String id;
  final turns = <ChatTurn>[];
  AIContext context = const AIContext();

  String get title {
    if (turns.isEmpty) return 'New conversation';
    final prompt = turns.first.request.prompt.replaceAll(RegExp(r'\s+'), ' ');
    return prompt.length > 46 ? '${prompt.substring(0, 46)}…' : prompt;
  }
}

class ChatTurn {
  ChatTurn(this.request, this.jobId);

  final AIRequest request;
  String jobId;
}
