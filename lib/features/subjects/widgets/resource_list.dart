import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/subject_offering.dart';
import 'syllabus_units.dart';

class ResourceList extends StatelessWidget {
  const ResourceList({super.key, required this.tab, required this.offering});

  final ResourceTab tab;
  final SubjectOffering offering;

  List<StudyResource> get _items => switch (tab) {
    ResourceTab.syllabus => const [],
    ResourceTab.notes => [
      for (var index = 0; index < offering.syllabus.length; index++)
        StudyResource(
          '${syllabusUnitLabels[index]} notes',
          'Study outline',
          offering.syllabus[index],
        ),
    ],
    ResourceTab.pyqs => const [
      StudyResource(
        '2025 mid-semester paper',
        '2025 · Mid-semester examination',
        'Sample questions: define two concepts from Unit I, compare their uses, and work through an example from Unit II.',
      ),
      StudyResource(
        '2024 end-semester paper',
        '2024 · End-semester examination',
        'Sample questions: explain one method from each unit and justify which method you would choose for a practical example.',
      ),
    ],
    ResourceTab.playlists => [
      StudyResource(
        '${offering.subject.title} foundations',
        'Video playlist · Units I–II',
        'Sample viewing order: introduction, core definitions, and a worked example for each unit. This is a playlist preview.',
      ),
      const StudyResource(
        'Worked examples and revision',
        'Video playlist · Units III–IV',
        'Sample viewing order: a worked problem for Unit III, an application for Unit IV, and a recap. This is a playlist preview.',
      ),
    ],
    ResourceTab.lab =>
      offering.subject.code == 'DBMS'
          ? const [
              StudyResource(
                'Build a relational schema',
                'Experiment · Schema design',
                'Draft a schema for a library catalog, identify its keys, and test which constraints preserve data integrity.',
              ),
              StudyResource(
                'Query a sample catalog',
                'Practical worksheet · SQL',
                'Practice joins, grouping and aggregates on sample catalog tables. Explain how each query handles duplicate values.',
              ),
            ]
          : const [
              StudyResource(
                'Measure sorting performance',
                'Experiment · Algorithm analysis',
                'Compare merge sort and quicksort using sorted, reverse-sorted and randomly ordered inputs. Record elapsed times and explain the differences.',
              ),
              StudyResource(
                'Solve the knapsack problem',
                'Practical worksheet · Dynamic programming',
                'Build a table for a small 0/1 knapsack problem and trace the decisions that reconstruct the chosen items.',
              ),
            ],
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final item in _items)
        Column(
          children: [
            const Divider(height: 1, color: AppColors.border),
            ListTile(
              leading: Icon(switch (tab) {
                ResourceTab.pyqs => Icons.description_outlined,
                ResourceTab.playlists => Icons.play_circle_outline_rounded,
                ResourceTab.lab => Icons.science_outlined,
                _ => Icons.menu_book_outlined,
              }, color: AppColors.accent),
              title: Text(item.title),
              subtitle: Text(item.detail),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(item.title),
                  content: SingleChildScrollView(
                    child: Text(
                      '${offering.subject.title}\nIllustrative mock resource\n\n${item.preview}',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
    ],
  );
}
