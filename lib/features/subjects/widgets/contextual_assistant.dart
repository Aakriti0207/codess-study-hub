import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/ai_repository.dart';
import '../../saved/saved_session.dart';

class ContextualAssistant extends StatefulWidget {
  const ContextualAssistant({
    super.key,
    required this.desktop,
    required this.subject,
    required this.academicContext,
    required this.section,
    required this.prompts,
    this.initiallyOpen,
    this.documentTitle,
    this.resourceId,
    this.courseId,
    this.resourceFileId,
    this.pageNumber,
  });

  final bool desktop;
  final String subject;
  final String academicContext;
  final String section;
  final List<String> prompts;
  final bool? initiallyOpen;
  final String? documentTitle;
  final String? resourceId;
  final String? courseId;
  final String? resourceFileId;
  final int? pageNumber;

  @override
  State<ContextualAssistant> createState() => _ContextualAssistantState();
}

enum _ResizeHandle {
  top(0, -1, SystemMouseCursors.resizeUpDown),
  bottom(0, 1, SystemMouseCursors.resizeUpDown),
  left(-1, 0, SystemMouseCursors.resizeLeftRight),
  right(1, 0, SystemMouseCursors.resizeLeftRight),
  topLeft(-1, -1, SystemMouseCursors.resizeUpLeftDownRight),
  topRight(1, -1, SystemMouseCursors.resizeUpRightDownLeft),
  bottomLeft(-1, 1, SystemMouseCursors.resizeUpRightDownLeft),
  bottomRight(1, 1, SystemMouseCursors.resizeUpLeftDownRight);

  const _ResizeHandle(this.x, this.y, this.cursor);
  final int x;
  final int y;
  final MouseCursor cursor;
}

class _ContextualAssistantState extends State<ContextualAssistant> {
  static const _inset = 14.0;
  static const _minimum = Size(300, 280);
  static const _maximum = Size(620, 720);
  static const _handleThickness = 9.0;
  static const _cornerSize = 20.0;

  final _input = TextEditingController();
  final _conversation = ScrollController();
  final _launcherFocus = FocusNode();
  final _messages = <({String prompt, String answer})>[];
  final _responseTimers = <Timer>{};
  String? _sessionId;
  Rect? _window;
  Rect? _gestureWindow;
  Offset? _gestureOrigin;
  bool? _open;

  @override
  void dispose() {
    for (final timer in _responseTimers) {
      timer.cancel();
    }
    _input.dispose();
    _conversation.dispose();
    _launcherFocus.dispose();
    super.dispose();
  }

  void _send(String value) {
    final prompt = value.trim();
    if (prompt.isEmpty) return;
    final promptContext = widget.documentTitle == null
        ? '${widget.section} for ${widget.subject}'
        : '${widget.documentTitle}, page ${widget.pageNumber}';
    final session = SavedSession.maybeOf(context);
    final user = session?.auth.userId;
    if (session == null || user == null) {
      _addMessage(prompt, MockAIRepository.preview(promptContext));
    } else {
      final fileId = widget.resourceFileId;
      final action = switch (prompt) {
        'Summarize this document' when fileId != null => AIAction.summarizePdf,
        'Explain this page' when fileId != null => AIAction.explainPage,
        'Generate practice questions' => AIAction.practiceQuestions,
        'Create short revision notes' => AIAction.revisionNotes,
        _ => AIAction.ask,
      };
      try {
        final job = session.ai.request(
          AIRequest(
            prompt: prompt,
            action: action,
            context: AIContext(
              courseId: widget.courseId,
              resourceFileId: fileId,
              pageNumber: fileId == null ? null : widget.pageNumber,
            ),
            sessionId: _sessionId,
          ),
        );
        _sessionId = job.sessionId;
        final index = _messages.length;
        _addMessage(prompt, 'Preparing a simulated reply…');
        late final Timer timer;
        timer = Timer(const Duration(milliseconds: 500), () {
          _responseTimers.remove(timer);
          if (!mounted || session.auth.userId != user) return;
          final result = session.ai.getJob(job.id);
          setState(
            () => _messages[index] = (
              prompt: prompt,
              answer:
                  result?.answer ?? 'The simulated response is unavailable.',
            ),
          );
        });
        _responseTimers.add(timer);
      } on FormatException catch (error) {
        _addMessage(prompt, error.message);
      } on StateError {
        _addMessage(prompt, 'The simulated response is unavailable.');
      }
    }
    _input.clear();
  }

  void _addMessage(String prompt, String answer) {
    setState(() => _messages.add((prompt: prompt, answer: answer)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_conversation.hasClients) return;
      final bottom = _conversation.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _conversation.jumpTo(bottom);
      } else {
        _conversation.animateTo(
          bottom,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _close() {
    FocusScope.of(context).focusedChild?.unfocus();
    setState(() => _open = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open == false) _launcherFocus.requestFocus();
    });
  }

  Rect _fitWindow(Rect bounds) {
    final initialHeight = (bounds.height * .45).clamp(_minimum.height, 400.0);
    final wanted =
        _window ??
        Rect.fromLTWH(
          bounds.right - 360,
          bounds.bottom - initialHeight,
          360,
          initialHeight.toDouble(),
        );
    final width = wanted.width.clamp(
      math.min(_minimum.width, bounds.width),
      math.min(_maximum.width, bounds.width),
    );
    final height = wanted.height.clamp(
      math.min(_minimum.height, bounds.height),
      math.min(_maximum.height, bounds.height),
    );
    return Rect.fromLTWH(
      wanted.left.clamp(bounds.left, bounds.right - width),
      wanted.top.clamp(bounds.top, bounds.bottom - height),
      width.toDouble(),
      height.toDouble(),
    );
  }

  Rect _resize(Rect start, Rect bounds, _ResizeHandle handle, Offset delta) {
    final minWidth = math.min(_minimum.width, bounds.width);
    final minHeight = math.min(_minimum.height, bounds.height);
    var left = start.left;
    var right = start.right;
    var top = start.top;
    var bottom = start.bottom;
    if (handle.x < 0) {
      left = (left + delta.dx).clamp(
        math.max(bounds.left, right - _maximum.width),
        right - minWidth,
      );
    } else if (handle.x > 0) {
      right = (right + delta.dx).clamp(
        left + minWidth,
        math.min(bounds.right, left + _maximum.width),
      );
    }
    if (handle.y < 0) {
      top = (top + delta.dy).clamp(
        math.max(bounds.top, bottom - _maximum.height),
        bottom - minHeight,
      );
    } else if (handle.y > 0) {
      bottom = (bottom + delta.dy).clamp(
        top + minHeight,
        math.min(bounds.bottom, top + _maximum.height),
      );
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  void _beginGesture(DragStartDetails details, Rect frame) {
    _gestureOrigin = details.globalPosition;
    _gestureWindow = frame;
  }

  void _updateGesture(
    DragUpdateDetails details,
    Rect bounds, [
    _ResizeHandle? handle,
  ]) {
    final start = _gestureWindow;
    final origin = _gestureOrigin;
    if (start == null || origin == null) return;
    final delta = details.globalPosition - origin;
    setState(() {
      _window = handle == null
          ? Rect.fromLTWH(
              (start.left + delta.dx).clamp(
                bounds.left,
                bounds.right - start.width,
              ),
              (start.top + delta.dy).clamp(
                bounds.top,
                bounds.bottom - start.height,
              ),
              start.width,
              start.height,
            )
          : _resize(start, bounds, handle, delta);
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final available = constraints.biggest;
      if (available.width < 64 || available.height < 64) {
        return const SizedBox.shrink();
      }
      final desktopWindow = widget.desktop && available.height >= 180;
      final open = _open ?? widget.initiallyOpen ?? widget.desktop;
      final canShowPanel = available.height >= 145;
      final bounds = Rect.fromLTRB(
        _inset,
        _inset,
        available.width - _inset,
        available.height - _inset,
      );
      final sheetHeight = math.min(490.0, available.height - 8);
      final frame = desktopWindow
          ? _fitWindow(bounds)
          : Rect.fromLTWH(
              0,
              available.height - sheetHeight,
              available.width,
              sheetHeight,
            );
      final duration = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250);

      return ClipRect(
        child: Stack(
          children: [
            if (!open || !canShowPanel)
              Positioned(
                right: _inset + 4,
                bottom: _inset + 4,
                child: FloatingActionButton(
                  heroTag: null,
                  focusNode: _launcherFocus,
                  tooltip: 'Open mock AI assistant',
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.background,
                  shape: const CircleBorder(),
                  onPressed: () => setState(() => _open = true),
                  child: const Icon(Icons.auto_awesome_rounded),
                ),
              ),
            if (canShowPanel)
              Positioned.fromRect(
                rect: frame,
                child: IgnorePointer(
                  ignoring: !open,
                  child: ExcludeSemantics(
                    excluding: !open,
                    child: ExcludeFocus(
                      excluding: !open,
                      child: AnimatedSlide(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        offset: open
                            ? Offset.zero
                            : Offset(0, desktopWindow ? .06 : 1),
                        child: AnimatedOpacity(
                          duration: duration,
                          opacity: open ? 1 : 0,
                          child: CallbackShortcuts(
                            bindings: {
                              const SingleActivator(LogicalKeyboardKey.escape):
                                  _close,
                            },
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                _panel(desktopWindow, frame, bounds),
                                if (desktopWindow)
                                  for (final handle in _ResizeHandle.values)
                                    _resizeRegion(handle, frame, bounds),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _resizeRegion(_ResizeHandle handle, Rect frame, Rect bounds) {
    final corner = handle.x != 0 && handle.y != 0;
    final size = corner ? _cornerSize : _handleThickness;
    return Positioned(
      left: handle.x < 0 ? 0 : (handle.x == 0 ? _cornerSize : null),
      right: handle.x > 0 ? 0 : (handle.x == 0 ? _cornerSize : null),
      top: handle.y < 0 ? 0 : (handle.y == 0 ? _cornerSize : null),
      bottom: handle.y > 0 ? 0 : (handle.y == 0 ? _cornerSize : null),
      width: handle.x == 0 ? null : size,
      height: handle.y == 0 ? null : size,
      child: MouseRegion(
        cursor: handle.cursor,
        child: GestureDetector(
          key: ValueKey('assistant-resize-${handle.name}'),
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: (details) => _beginGesture(details, frame),
          onPanUpdate: (details) => _updateGesture(details, bounds, handle),
        ),
      ),
    );
  }

  Widget _panel(bool desktopWindow, Rect frame, Rect bounds) => Material(
    key: const ValueKey('assistant-panel'),
    color: AppColors.surface.withValues(alpha: .98),
    elevation: 14,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: desktopWindow
          ? BorderRadius.circular(20)
          : const BorderRadius.vertical(top: Radius.circular(22)),
      side: const BorderSide(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: MouseRegion(
                cursor: desktopWindow
                    ? SystemMouseCursors.move
                    : MouseCursor.defer,
                child: GestureDetector(
                  key: const ValueKey('assistant-header'),
                  behavior: HitTestBehavior.opaque,
                  dragStartBehavior: DragStartBehavior.down,
                  onPanStart: desktopWindow
                      ? (details) => _beginGesture(details, frame)
                      : null,
                  onPanUpdate: desktopWindow
                      ? (details) => _updateGesture(details, bounds)
                      : null,
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(17, 14, 4, 14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 17,
                          color: AppColors.accent,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'AI Assistant · Mock',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: IconButton(
                tooltip: 'Close assistant',
                onPressed: _close,
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ),
          ],
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: SingleChildScrollView(
            controller: _conversation,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.subject,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.academicContext,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                if (widget.documentTitle case final title?) ...[
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Page ${widget.pageNumber}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  'Try a prompt for ${widget.section}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final prompt in widget.prompts)
                      ActionChip(
                        label: Text(prompt),
                        labelStyle: const TextStyle(fontSize: 12),
                        backgroundColor: AppColors.elevated,
                        side: const BorderSide(color: AppColors.border),
                        shape: const StadiumBorder(),
                        onPressed: () => _send(prompt),
                      ),
                  ],
                ),
                for (final message in _messages)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: .13),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              child: SelectableText(message.prompt),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          message.answer,
                          style: const TextStyle(
                            color: AppColors.muted,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Padding(
          padding: const EdgeInsets.fromLTRB(13, 10, 10, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _send,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Enter a mock message',
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AppColors.accent),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Send mock message',
                color: AppColors.accent,
                onPressed: () => _send(_input.text),
                icon: const Icon(Icons.send_rounded, size: 19),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
