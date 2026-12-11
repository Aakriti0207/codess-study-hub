import 'package:flutter/material.dart';

import '../../../data/models/academic_resource.dart';
import 'resource_tile.dart';

class ResourceGrid extends StatelessWidget {
  const ResourceGrid({
    super.key,
    required this.resources,
    required this.onOpen,
    this.showStars = false,
    this.details,
  });

  final List<AcademicResource> resources;
  final ValueChanged<AcademicResource> onOpen;
  final bool showStars;
  final String? Function(AcademicResource)? details;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 16.0;
      final width = constraints.maxWidth;
      final columns = width >= 960 ? 3 : (width >= 580 ? 2 : 1);
      final tileWidth = (width - gap * (columns - 1)) / columns;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var start = 0; start < resources.length; start += columns) ...[
            if (start > 0) const SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final resource
                      in resources.skip(start).take(columns)) ...[
                    if (resource != resources[start])
                      const SizedBox(width: gap),
                    SizedBox(
                      width: tileWidth,
                      child: ResourceTile(
                        key: ValueKey(resource.id),
                        resource: resource,
                        onOpen: () => onOpen(resource),
                        showStar: showStars,
                        details: details?.call(resource),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}
