import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../data/repositories/academic_repository.dart';
import '../../data/repositories/ai_repository.dart';
import '../../data/repositories/resource_repository.dart';
import '../../shared/widgets/student_page.dart';
import '../saved/saved_session.dart';
import 'ai_context_dialog.dart';

const _suggestions = [
  ('Explain a difficult concept', AIAction.ask),
  ('Create a revision plan', AIAction.studyPlan),
  ('Quiz me on a subject', AIAction.practiceQuestions),
  ('Help me solve a question', AIAction.ask),
];

class AIAssistantPage extends StatelessWidget {
  const AIAssistantPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SavedSession.of(context);
    final user = session.auth.userId;
    if (user != null) return _Workspace(key: ValueKey(user), ai: session.ai);
    return const StudentPage(
      maxWidth: 680,
      child: Column(
        children: [
          _Intro(),
          SizedBox(height: 24),
          StudentSignIn(
            message: 'Sign in to start a conversation with the mock study assistant.',
          ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      StudyHeading("Let's make it ", 'click.', centered: true),
      SizedBox(height: 12),
      Text(
        'A simulated study assistant for practice, explanations and revision.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted),
      ),
    ],
  );
}

class _Workspace extends StatefulWidget {
  const _Workspace({super.key, required this.ai});
  final MockAIRepository ai;

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  final _drawer = GlobalKey<ScaffoldState>();
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  late ChatConversation? _active = widget.ai.conversations.firstOrNull;
  AIContext _draftContext = const AIContext();
  bool _historyOpen = true;
  Timer? _poll;
  String? _error;

  AIContext get _context => _active?.context ?? _draftContext;
  bool get _busy =>
      _active?.turns.any((turn) {
        final status = widget.ai.getJob(turn.jobId)?.status;
        return status == AIJobStatus.queued || status == AIJobStatus.running;
      }) ??
      false;

  @override
  void initState() {
    super.initState();
    _watchJobs();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _watchJobs() {
    _poll?.cancel();
    if (!_busy) return;
    _poll = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      if (!mounted || SavedSession.maybeOf(context)?.auth.userId == null) {
        timer.cancel();
        return;
      }
      if (_busy) return;
      final nearBottom =
          !_scroll.hasClients || _scroll.position.extentAfter < 96;
      setState(() {});
      if (nearBottom) _scrollDown();
      timer.cancel();
    });
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final bottom = _scroll.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(bottom);
      } else {
        _scroll.animateTo(
          bottom,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _select(ChatConversation? conversation) {
    _input.clear();
    setState(() {
      _active = conversation;
      _draftContext = const AIContext();
      _error = null;
    });
    _watchJobs();
    _scrollDown();
    if (_drawer.currentState?.isDrawerOpen == true) {
      _drawer.currentState!.closeDrawer();
    }
  }

  void _send(String message, [AIAction action = AIAction.ask]) {
    final prompt = message.trim();
    if (prompt.isEmpty || _busy) return;
    try {
      final academic = _context;
      final active = _active ?? widget.ai.startConversation();
      final request = AIRequest(
        prompt: prompt,
        action: action,
        context: academic,
        sessionId: active.id,
      );
      final job = widget.ai.request(request);
      setState(() {
        _active = active;
        active.context = academic;
        active.turns.add(ChatTurn(request, job.id));
        _error = null;
      });
      _input.clear();
      _watchJobs();
      _scrollDown();
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    } on StateError {
      setState(() => _error = 'Could not start the simulated response.');
    }
  }

  void _retry(ChatTurn turn) {
    try {
      final job = widget.ai.request(turn.request);
      setState(() {
        turn.jobId = job.id;
        _error = null;
      });
      _watchJobs();
    } catch (_) {
      setState(() => _error = 'Could not regenerate this response.');
    }
  }

  Future<void> _delete(ChatConversation conversation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete conversation?'),
        content: Text(conversation.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    widget.ai.deleteSession(conversation.id);
    if (_active == conversation) {
      _select(widget.ai.conversations.firstOrNull);
    } else {
      setState(() {});
    }
  }

  Future<void> _editContext() async {
    final selected = await showDialog<AIContext>(
      context: context,
      builder: (_) => AIContextDialog(initial: _context),
    );
    if (selected != null && mounted) _setContext(selected);
  }

  void _setContext(AIContext value) => setState(() {
    if (_active case final active?) {
      active.context = value;
    } else {
      _draftContext = value;
    }
  });

  String get _contextLabel {
    final selected = _context;
    final course = const AcademicRepository().offeringById(selected.courseId);
    if (course == null) return 'Add academic context';
    final unit = course.syllabus
        .asMap()
        .keys
        .where((index) => course.unitId(index) == selected.unitId)
        .firstOrNull;
    final resourceId = selected.resourceFileId?.replaceFirst(
      RegExp(r'-pdf$'),
      '',
    );
    final file = resourceId == null
        ? null
        : const ResourceRepository().approvedById(resourceId);
    return [
      course.subject.title,
      if (unit != null) 'Unit ${unit + 1}',
      if (file != null) file.title,
      if (selected.pageNumber case final page?) 'Page $page',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 820;
      return Scaffold(
        key: _drawer,
        backgroundColor: AppColors.background,
        resizeToAvoidBottomInset: false,
        drawer: wide ? null : Drawer(child: _history()),
        body: Row(
          children: [
            if (wide && _historyOpen) ...[
              SizedBox(width: 240, child: _history()),
              const VerticalDivider(width: 1, color: AppColors.border),
            ],
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: wide && _historyOpen
                            ? 'Hide conversation history'
                            : 'Show conversation history',
                        onPressed: wide
                            ? () => setState(() => _historyOpen = !_historyOpen)
                            : () => _drawer.currentState?.openDrawer(),
                        icon: const Icon(Icons.view_sidebar_outlined),
                      ),
                      Expanded(
                        child: Text(
                          _active?.title ?? 'AI Assistant',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (!wide || !_historyOpen)
                        IconButton(
                          tooltip: 'New conversation',
                          onPressed: () => _select(null),
                          icon: const Icon(Icons.add),
                        ),
                    ],
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  Expanded(child: _messages()),
                  _composer(),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _history() => Material(
    color: AppColors.surface,
    child: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: OutlinedButton.icon(
              onPressed: () => _select(null),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New conversation'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Recent conversations',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final conversation in widget.ai.conversations)
                  ListTile(
                    dense: true,
                    selected: identical(conversation, _active),
                    selectedColor: AppColors.accent,
                    title: Text(
                      conversation.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _select(conversation),
                    trailing: IconButton(
                      tooltip: 'Delete conversation',
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () => _delete(conversation),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _messages() {
    final active = _active;
    if (active == null || active.turns.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _Intro(),
                    const SizedBox(height: 22),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (prompt, action) in _suggestions)
                          OutlinedButton(
                            onPressed: () => _send(prompt, action),
                            child: Text(prompt),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      key: ValueKey(active.id),
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      itemCount: active.turns.length,
      itemBuilder: (context, index) {
        final turn = active.turns[index];
        final job = widget.ai.getJob(turn.jobId);
        final answer = job?.answer;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('You', style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 4),
                SelectableText(turn.request.prompt),
                const SizedBox(height: 14),
                const Text(
                  'Study assistant',
                  style: TextStyle(color: AppColors.accent),
                ),
                const SizedBox(height: 4),
                if (answer != null)
                  SelectableText(answer)
                else if (job == null || job.status == AIJobStatus.failed)
                  const Text('The simulated response is unavailable.')
                else
                  const Text(
                    'Preparing a simulated reply…',
                    semanticsLabel: 'Preparing a simulated reply',
                  ),
                if (answer != null ||
                    job == null ||
                    job.status == AIJobStatus.failed)
                  Wrap(
                    children: [
                      if (answer != null)
                        IconButton(
                          tooltip: 'Copy response',
                          icon: const Icon(Icons.copy_outlined, size: 17),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: answer),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Response copied.'),
                                ),
                              );
                            }
                          },
                        ),
                      IconButton(
                        tooltip: 'Regenerate response',
                        icon: const Icon(Icons.refresh, size: 19),
                        onPressed: _busy ? null : () => _retry(turn),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _composer() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 730),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: TextButton.icon(
                    onPressed: _editContext,
                    icon: const Icon(Icons.school_outlined, size: 18),
                    label: Text(
                      _contextLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (_context.courseId != null)
                  IconButton(
                    tooltip: 'Remove academic context',
                    onPressed: () => _setContext(const AIContext()),
                    icon: const Icon(Icons.close, size: 18),
                  ),
              ],
            ),
            if (_error case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: MediaQuery.viewInsetsOf(context).bottom > 0
                        ? 2
                        : 4,
                    inputFormatters: [LengthLimitingTextInputFormatter(4000)],
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      hintText: 'Ask a study question',
                      labelText: 'Message',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Send message',
                  onPressed: _busy ? null : () => _send(_input.text),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
