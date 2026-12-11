import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/theme/app_colors.dart';

class PdfViewport extends StatelessWidget {
  const PdfViewport({
    super.key,
    required this.source,
    required this.controller,
    required this.onReady,
    required this.onPageChanged,
    required this.onRetry,
  });

  final PdfDocumentRef source;
  final PdfViewerController controller;
  final ValueChanged<PdfDocument> onReady;
  final ValueChanged<int?> onPageChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => PdfViewer(
    source,
    controller: controller,
    params: PdfViewerParams(
      backgroundColor: AppColors.elevated,
      layoutStrategy: const SequentialPagesLayout(spacing: 14, margin: 16),
      sizeDelegateProvider: PdfViewerSizeDelegateProviderLegacy(
        minScale: .12,
        useAlternativeFitScaleAsMinScale: false,
        calculateInitialZoom: (document, controller, fit, cover) {
          final page = controller.layout.pageLayouts.first.inflate(
            controller.layout.margin,
          );
          final view = controller.viewSize;
          return math.min(view.width / page.width, view.height / page.height);
        },
      ),
      pageAnchor: PdfPageAnchor.topCenter,
      underflowAnchor: PdfPageAnchor.topCenter,
      maxImageBytesCachedOnMemory: 32 * 1024 * 1024,
      onViewerReady: (document, _) => onReady(document),
      onPageChanged: onPageChanged,
      loadingBannerBuilder: (context, received, total) => const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading PDF'),
      ),
      errorBannerBuilder: (context, error, stack, source) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('This PDF could not be loaded.'),
              TextButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      ),
    ),
  );
}
