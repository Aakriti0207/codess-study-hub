import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/theme/app_colors.dart';

class PdfThumbnails extends StatefulWidget {
  const PdfThumbnails({
    super.key,
    required this.document,
    required this.page,
    required this.onSelect,
  });

  final PdfDocument document;
  final int page;
  final ValueChanged<int> onSelect;

  @override
  State<PdfThumbnails> createState() => _PdfThumbnailsState();
}

class _PdfThumbnailsState extends State<PdfThumbnails> {
  static const _extent = 114.0;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(covariant PdfThumbnails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page ||
        oldWidget.document != widget.document) {
      _reveal();
    }
  }

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final start = (widget.page - 1) * _extent;
    final end = start + _extent;
    if (start < position.pixels ||
        end > position.pixels + position.viewportDimension) {
      final offset =
          start < position.pixels || position.viewportDimension < _extent
          ? start
          : end - position.viewportDimension;
      _scroll.jumpTo(offset.clamp(0.0, position.maxScrollExtent));
    }
  });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    child: Scrollbar(
      controller: _scroll,
      child: ListView.builder(
        controller: _scroll,
        itemExtent: _extent,
        itemCount: widget.document.pages.length,
        itemBuilder: (context, index) {
          final page = index + 1;
          final selected = page == widget.page;
          return Padding(
            padding: const EdgeInsets.all(6),
            child: Semantics(
              button: true,
              selected: selected,
              label: 'Go to page $page',
              child: InkWell(
                key: ValueKey('thumbnail-$page'),
                borderRadius: BorderRadius.circular(7),
                onTap: () => widget.onSelect(page),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: selected ? AppColors.accent : AppColors.border,
                    ),
                  ),
                  padding: const EdgeInsets.all(5),
                  child: Column(
                    children: [
                      Expanded(
                        child: PdfPageView(
                          document: widget.document,
                          pageNumber: page,
                          maximumDpi: 30,
                          decoration: const BoxDecoration(color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 3),
                      ExcludeSemantics(
                        child: Text(
                          '$page',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
