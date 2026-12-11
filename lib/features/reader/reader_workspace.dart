import 'dart:math' as math;

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/academic_resource.dart';
import '../../data/models/subject_offering.dart';
import '../../data/repositories/resource_repository.dart';
import '../subjects/widgets/contextual_assistant.dart';
import 'pdf_document.dart';
import 'pdf_viewport.dart';
import 'pdf_thumbnails.dart';
import 'reader_path.dart';
import 'reader_resources.dart';
import '../saved/saved_session.dart';

class ReaderWorkspace extends StatefulWidget {
  const ReaderWorkspace({
    super.key,
    required this.resource,
    required this.offering,
    required this.fullscreen,
    this.pdfSource = bundledPdf,
  });

  final AcademicResource resource;
  final SubjectOffering offering;
  final bool fullscreen;
  final PdfSource pdfSource;

  @override
  State<ReaderWorkspace> createState() => _ReaderWorkspaceState();
}

class _ReaderWorkspaceState extends State<ReaderWorkspace> {
  late PdfViewerController _controller;
  late PdfDocumentRef _source;
  PdfDocument? _document;
  int _viewerGeneration = 0;
  bool _resourcesOpen = true;
  bool _thumbnailsOpen = false;
  int _page = 1;
  int _zoomPercent = 0;

  int get _pageCount => _document?.pages.length ?? 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ReaderWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resource.id != widget.resource.id) _reload();
  }

  void _reload() {
    _controller.removeListener(_syncZoom);
    _load();
  }

  void _load() {
    _source = widget.pdfSource(widget.resource.documentReference);
    _controller = PdfViewerController()..addListener(_syncZoom);
    _document = null;
    _page = 1;
    _zoomPercent = 0;
    _viewerGeneration++;
  }

  void _syncZoom() {
    if (_document == null || !_controller.isReady) return;
    final percent = (_controller.currentZoom * 100).round();
    if (_zoomPercent == percent) return;
    final generation = _viewerGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          generation == _viewerGeneration &&
          _zoomPercent != percent) {
        setState(() => _zoomPercent = percent);
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_syncZoom);
    super.dispose();
  }

  String get _subjectPath {
    final tab = switch (widget.resource.type) {
      AcademicResourceType.notes => ResourceTab.notes,
      AcademicResourceType.pyq => ResourceTab.pyqs,
      AcademicResourceType.lab => ResourceTab.lab,
    };
    return '/subjects/${widget.offering.id}?tab=${tab.name}';
  }

  void _open(AcademicResource resource) => context.go(readerPath(resource.id));

  void _fullscreen() => context.replace(
    readerPath(widget.resource.id, fullscreen: !widget.fullscreen),
  );

  Duration get _motion => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 180);

  void _fit({required bool widthOnly}) {
    if (!_controller.isReady || _pageCount == 0) return;
    final view = _controller.viewSize;
    final page = _controller.layout.pageLayouts[_page - 1];
    final padded = page.inflate(_controller.layout.margin);
    final scale = widthOnly
        ? view.width / padded.width
        : math.min(view.width / padded.width, view.height / padded.height);
    final position = widthOnly
        ? Offset(page.center.dx, _controller.centerPosition.dy)
        : page.center;
    _controller.goTo(
      _controller.calcMatrixFor(position, zoom: scale),
      duration: _motion,
    );
  }

  void _zoom(double multiplier) {
    if (!_controller.isReady) return;
    _controller.setZoom(
      _controller.centerPosition,
      (_controller.currentZoom * multiplier).clamp(.12, 8.0),
      duration: _motion,
    );
  }

  void _goToPage(int page) {
    if (!_controller.isReady || page < 1 || page > _pageCount) return;
    _controller.goToPage(
      pageNumber: page,
      anchor: PdfPageAnchor.topCenter,
      duration: _motion,
    );
  }

  Future<void> _jump() async {
    final generation = _viewerGeneration;
    final page = await showDialog<int>(
      context: context,
      builder: (context) => _PageJumpDialog(page: _page, count: _pageCount),
    );
    if (mounted && generation == _viewerGeneration && page != null) {
      _goToPage(page);
    }
  }

  Future<void> _download() async {
    final resource = widget.resource;
    try {
      late final Uint8List bytes;
      if (resource.documentReference.startsWith('contribution:')) {
        final contributionId = resource.documentReference.substring(
          'contribution:'.length,
        );
        final uploaded = SavedSession.maybeOf(context)?.contributions
            .pdfBytesForContribution(contributionId);
        if (uploaded == null) {
          throw StateError('The submitted PDF is unavailable on this device.');
        }
        bytes = uploaded;
      } else {
        final data = await rootBundle.load(resource.documentReference);
        bytes = Uint8List.sublistView(data);
      }
      await FileSaver.instance.saveAs(
        name: resource.id,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
        bytes: bytes,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not export this PDF.')),
        );
      }
    }
  }

  Future<void> _reportResource() async {
    var reason = 'other';
    final description = TextEditingController();
    final form = GlobalKey<FormState>();
    final session = SavedSession.maybeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Report this resource'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: reason,
                  decoration: const InputDecoration(labelText: 'Reason'),
                  items: const [
                    DropdownMenuItem(
                      value: 'copyright',
                      child: Text('Copyright concern'),
                    ),
                    DropdownMenuItem(
                      value: 'incorrect_mapping',
                      child: Text('Incorrect course mapping'),
                    ),
                    DropdownMenuItem(
                      value: 'duplicate',
                      child: Text('Duplicate resource'),
                    ),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (value) {
                    if (value != null) update(() => reason = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: description,
                  autofocus: true,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Describe the issue',
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Enter a short description.'
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Submit report'),
            ),
          ],
        ),
      ),
    );
    if (submitted == true && mounted) {
      try {
        final repository = session?.admin;
        if (repository == null) {
          throw StateError('The report service is unavailable.');
        }
        await repository.reportResource(
          widget.resource.id,
          reason: reason,
          description: description.text,
        );
        messenger.showSnackBar(
          const SnackBar(content: Text('Report submitted for review.')),
        );
      } catch (error) {
        messenger.showSnackBar(
          SnackBar(content: Text('Could not submit report: $error')),
        );
      }
    }
    description.dispose();
  }

  List<AcademicResource> get _resources => const ResourceRepository()
      .approvedForOffering(widget.offering.id, widget.resource.type);

  Future<void> _openDrawer() async {
    final selected = await showGeneralDialog<AcademicResource>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss resources',
      barrierColor: Colors.black54,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          SlideTransition(
            position: Tween(
              begin: const Offset(-1, 0),
              end: Offset.zero,
            ).animate(animation.drive(CurveTween(curve: Curves.easeOutCubic))),
            child: child,
          ),
      pageBuilder: (context, animation, secondaryAnimation) => SafeArea(
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            heightFactor: .94,
            child: SizedBox(
              width: math.min(310, MediaQuery.sizeOf(context).width - 28),
              child: ReaderResources(
                resources: _resources,
                activeId: widget.resource.id,
                onOpen: (resource) => Navigator.of(context).pop(resource),
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted && selected != null) _open(selected);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop =
          constraints.maxWidth >= 680 && constraints.maxHeight >= 350;
      final panelVisible = desktop && _resourcesOpen && !widget.fullscreen;
      final duration = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220);
      return CallbackShortcuts(
        bindings: {
          if (widget.fullscreen)
            const SingleActivator(LogicalKeyboardKey.escape): _fullscreen,
        },
        child: Focus(
          autofocus: true,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              desktop ? 16 : 10,
              0,
              desktop ? 22 : 10,
              8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.fullscreen)
                  Row(
                    children: [
                      if (!panelVisible)
                        _control(
                          'Show resources',
                          Icons.menu_book_outlined,
                          desktop
                              ? () => setState(() => _resourcesOpen = true)
                              : _openDrawer,
                        ),
                      Expanded(child: _breadcrumbs()),
                    ],
                  ),
                if (!widget.fullscreen && constraints.maxHeight >= 150)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text(
                      widget.resource.title,
                      key: const ValueKey('reader-title'),
                      maxLines: constraints.maxHeight < 350 ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.display.copyWith(
                        fontSize: desktop ? 48 : 34,
                        height: 1.02,
                      ),
                    ),
                  ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedContainer(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        width: panelVisible ? 266 : 0,
                        child: ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.centerLeft,
                            minWidth: 266,
                            maxWidth: 266,
                            child: panelVisible
                                ? Padding(
                                    padding: const EdgeInsets.only(right: 14),
                                    child: ReaderResources(
                                      resources: _resources,
                                      activeId: widget.resource.id,
                                      onOpen: _open,
                                      onClose: () => setState(
                                        () => _resourcesOpen = false,
                                      ),
                                      closeLabel: 'Hide resources',
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      Expanded(child: _viewer(desktop, constraints.maxHeight)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _breadcrumbs() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        TextButton(onPressed: () => context.go('/'), child: const Text('Home')),
        const Icon(Icons.chevron_right_rounded, size: 15),
        TextButton(
          onPressed: () => context.go(_subjectPath),
          child: Text(widget.offering.subject.code),
        ),
        const Icon(Icons.chevron_right_rounded, size: 15),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            widget.resource.title,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
      ],
    ),
  );

  Widget _viewer(bool desktop, double height) {
    final generation = _viewerGeneration;
    final document = _document;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          children: [
            _toolbar(height),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_thumbnailsOpen && document != null) ...[
                    SizedBox(
                      key: const ValueKey('pdf-thumbnail-panel'),
                      width: desktop ? 116 : 82,
                      child: PdfThumbnails(
                        document: document,
                        page: _page,
                        onSelect: _goToPage,
                      ),
                    ),
                    const VerticalDivider(width: 1, color: AppColors.border),
                  ],
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PdfViewport(
                          key: ValueKey(generation),
                          source: _source,
                          controller: _controller,
                          onReady: (document) {
                            if (!mounted || generation != _viewerGeneration) {
                              return;
                            }
                            setState(() {
                              _document = document;
                              _page = _controller.pageNumber ?? 1;
                              _zoomPercent = (_controller.currentZoom * 100)
                                  .round();
                            });
                          },
                          onPageChanged: (page) {
                            if (!mounted ||
                                generation != _viewerGeneration ||
                                page == null ||
                                page == _page) {
                              return;
                            }
                            setState(() => _page = page);
                          },
                          onRetry: () => setState(_reload),
                        ),
                        if (!widget.fullscreen)
                          ContextualAssistant(
                            desktop: desktop,
                            initiallyOpen: false,
                            subject: widget.offering.subject.title,
                            academicContext: widget.offering.institution,
                            section: 'this PDF',
                            documentTitle: widget.resource.title,
                            resourceId: widget.resource.id,
                            courseId: widget.offering.id,
                            resourceFileId: widget.resource.fixtureFileId,
                            pageNumber: _page,
                            prompts: const [
                              'Summarize this document',
                              'Explain this page',
                              'Generate practice questions',
                              'Create short revision notes',
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolbar(double height) {
    final count = _pageCount;
    final ready = count > 0;
    final controls = [
      _control(
        _thumbnailsOpen ? 'Hide page thumbnails' : 'Show page thumbnails',
        Icons.view_sidebar_outlined,
        () => setState(() => _thumbnailsOpen = !_thumbnailsOpen),
      ),
      _control(
        'Previous page',
        Icons.chevron_left_rounded,
        ready && _page > 1 ? () => _goToPage(_page - 1) : null,
      ),
      TextButton(
        onPressed: ready ? _jump : null,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          foregroundColor: AppColors.text,
        ),
        child: Tooltip(
          message: 'Jump to page',
          child: Text(
            ready ? '$_page / $count' : '- / -',
            semanticsLabel: ready
                ? 'Page $_page of $count. Jump to page'
                : 'Page count unavailable',
          ),
        ),
      ),
      _control(
        'Next page',
        Icons.chevron_right_rounded,
        _page < count ? () => _goToPage(_page + 1) : null,
      ),
      _control(
        'Zoom out',
        Icons.remove_rounded,
        ready ? () => _zoom(.8) : null,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          ready ? '$_zoomPercent%' : '-',
          semanticsLabel: ready
              ? 'Zoom $_zoomPercent percent'
              : 'Zoom unavailable',
        ),
      ),
      _control('Zoom in', Icons.add_rounded, ready ? () => _zoom(1.25) : null),
      _control(
        'Fit page',
        Icons.fit_screen_outlined,
        ready ? () => _fit(widthOnly: false) : null,
      ),
      _control(
        'Fit width',
        Icons.width_wide_outlined,
        ready ? () => _fit(widthOnly: true) : null,
      ),
      _control(
        'Download PDF',
        Icons.download_outlined,
        ready ? _download : null,
      ),
      _control('Report resource', Icons.flag_outlined, _reportResource),
      _control(
        widget.fullscreen ? 'Exit fullscreen' : 'Fullscreen',
        widget.fullscreen
            ? Icons.fullscreen_exit_rounded
            : Icons.fullscreen_rounded,
        _fullscreen,
      ),
    ];
    return height < 260
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: controls),
          )
        : Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: controls,
          );
  }

  Widget _control(String label, IconData icon, VoidCallback? action) =>
      IconButton(
        tooltip: label,
        icon: Icon(icon, size: 20),
        onPressed: action,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: const EdgeInsets.all(8),
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
}

class _PageJumpDialog extends StatefulWidget {
  const _PageJumpDialog({required this.page, required this.count});

  final int page;
  final int count;

  @override
  State<_PageJumpDialog> createState() => _PageJumpDialogState();
}

class _PageJumpDialogState extends State<_PageJumpDialog> {
  final _form = GlobalKey<FormState>();
  late int _page = widget.page;

  void _submit() {
    if (_form.currentState!.validate()) {
      _form.currentState!.save();
      Navigator.of(context).pop(_page);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Jump to page'),
    content: Form(
      key: _form,
      child: TextFormField(
        initialValue: '${widget.page}',
        autofocus: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.go,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: 'Page number (1-${widget.count})',
        ),
        validator: (value) {
          final number = int.tryParse(value ?? '');
          return number == null || number < 1 || number > widget.count
              ? 'Enter a page between 1 and ${widget.count}.'
              : null;
        },
        onSaved: (value) => _page = int.parse(value!),
        onFieldSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Go')),
    ],
  );
}
