import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/subject_offering.dart';
import '../../../data/models/academic_resource.dart';
import '../../../data/repositories/resource_repository.dart';
import '../../../shared/widgets/resources/resource_grid.dart';
import '../../reader/reader_path.dart';
import '../../saved/saved_session.dart';

class ResourceList extends StatelessWidget {
  const ResourceList({super.key, required this.tab, required this.offering});

  final ResourceTab tab;
  final SubjectOffering offering;

  List<_PlaylistPreview> get _items => [
    _PlaylistPreview(
      '${offering.subject.title} foundations',
      'Video playlist · Units I–II',
      'Sample viewing order: introduction, core definitions, and a worked example for each unit. This is a playlist preview.',
    ),
    const _PlaylistPreview(
      'Worked examples and revision',
      'Video playlist · Units III–IV',
      'Sample viewing order: a worked problem for Unit III, an application for Unit IV, and a recap. This is a playlist preview.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    const repository = ResourceRepository();
    final type = switch (tab) {
      ResourceTab.notes => AcademicResourceType.notes,
      ResourceTab.pyqs => AcademicResourceType.pyq,
      ResourceTab.lab => AcademicResourceType.lab,
      _ => null,
    };
    if (type != null) {
      return ResourceGrid(
        resources: repository.approvedForOffering(offering.id, type),
        showStars: SavedSession.maybeOf(context) != null,
        onOpen: (resource) => context.go(readerPath(resource.id)),
      );
    }
    if (tab != ResourceTab.playlists) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in _items)
          Column(
            children: [
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                leading: const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppColors.accent,
                ),
                title: Text(item.title),
                subtitle: Text(item.detail),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _open(context, item.title, item.preview),
              ),
            ],
          ),
      ],
    );
  }

  void _open(BuildContext context, String title, String preview) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(
            '${offering.subject.title}\nIllustrative mock resource\n\n$preview',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _PlaylistPreview {
  const _PlaylistPreview(this.title, this.detail, this.preview);

  final String title;
  final String detail;
  final String preview;
}
