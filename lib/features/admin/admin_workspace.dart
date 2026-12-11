import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/academic_resource.dart';
import '../../data/models/contribution.dart';
import '../../data/models/mock_role.dart';
import '../../data/models/subject_offering.dart';
import '../../data/repositories/admin_repository.dart';
import '../saved/saved_session.dart';

enum _AdminSection {
  overview('Overview', Icons.space_dashboard_outlined),
  contributions('Contributions', Icons.rate_review_outlined),
  resources('Resources', Icons.library_books_outlined),
  reports('Reports', Icons.flag_outlined),
  catalogue('Academic Catalogue', Icons.account_tree_outlined);

  const _AdminSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class AdminWorkspace extends StatefulWidget {
  const AdminWorkspace({super.key});

  @override
  State<AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends State<AdminWorkspace> {
  _AdminSection _section = _AdminSection.overview;
  bool _collapsed = false;
  Future<AdminOverview>? _overview;
  Future<List<ContributionEntry>>? _contributions;
  Future<List<ResourceReport>>? _reports;
  String _contributionSearch = '';
  String _contributionStatus = 'all';
  String _resourceSearch = '';
  String _resourceInstitution = 'all';
  String _resourceCourse = 'all';
  String _resourceType = 'all';
  String _resourceStatus = 'all';
  String _reportStatus = 'all';

  void _reload(SavedSessionState session) {
    setState(() {
      _overview = session.admin.overview();
      _contributions = session.admin.listContributions();
      _reports = session.admin.listReports();
    });
  }

  void _ensureLoaded(SavedSessionState session) {
    _overview ??= session.admin.overview();
    _contributions ??= session.admin.listContributions();
    _reports ??= session.admin.listReports();
  }

  @override
  Widget build(BuildContext context) {
    final session = SavedSession.of(context);
    if (session.auth.role != MockRole.administrator) {
      return _AdminAccessGate(session: session);
    }
    _ensureLoaded(session);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 760;
            return Column(
              children: [
                if (compact)
                  _compactNavigation(session)
                else
                  Expanded(
                    child: Row(
                      children: [
                        _sidebar(session),
                        Expanded(child: _content(session)),
                      ],
                    ),
                  ),
                if (compact) Expanded(child: _content(session)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sidebar(SavedSessionState session) {
    final width = _collapsed ? 76.0 : 238.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.code_rounded, color: AppColors.accent),
                if (!_collapsed) ...[
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Codess Cafe',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                IconButton(
                  tooltip: _collapsed ? 'Expand sidebar' : 'Collapse sidebar',
                  onPressed: () => setState(() => _collapsed = !_collapsed),
                  icon: Icon(
                    _collapsed
                        ? Icons.chevron_right_rounded
                        : Icons.chevron_left_rounded,
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 8, 12, 8),
            child: Text(
              'ADMIN WORKSPACE',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final section in _AdminSection.values) _navItem(section),
          const Spacer(),
          _identity(session, compact: false),
        ],
      ),
    );
  }

  Widget _compactNavigation(SavedSessionState session) => Container(
    color: AppColors.surface,
    padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
    child: Column(
      children: [
        Row(
          children: [
            const Icon(Icons.code_rounded, color: AppColors.accent),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Admin workspace',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Return to student platform',
              onPressed: () => _returnToStudent(session),
              icon: const Icon(Icons.school_outlined),
            ),
            IconButton(
              tooltip: 'Sign out administrator',
              onPressed: () => _signOut(session),
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final section in _AdminSection.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(section.label),
                    selected: _section == section,
                    onSelected: (_) => setState(() => _section = section),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _navItem(_AdminSection section) {
    final selected = _section == section;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      child: Tooltip(
        message: _collapsed ? section.label : '',
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: () => setState(() => _section = section),
          child: Container(
            height: 44,
            padding: EdgeInsets.symmetric(horizontal: _collapsed ? 14 : 11),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.accent.withValues(alpha: .12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                Icon(
                  section.icon,
                  size: 19,
                  color: selected ? AppColors.accent : AppColors.muted,
                ),
                if (!_collapsed) ...[
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      section.label,
                      style: TextStyle(
                        color: selected ? AppColors.text : AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _identity(SavedSessionState session, {required bool compact}) =>
      Container(
        padding: const EdgeInsets.all(13),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: compact
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.elevated,
                        child: Icon(
                          Icons.admin_panel_settings_outlined,
                          size: 18,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Demo administrator',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12),
                            ),
                            Text(
                              'Simulated access',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => _returnToStudent(session),
                    icon: const Icon(Icons.school_outlined, size: 17),
                    label: const Text('Student platform'),
                  ),
                  TextButton.icon(
                    onPressed: () => _signOut(session),
                    icon: const Icon(Icons.logout_rounded, size: 17),
                    label: const Text('Sign out'),
                  ),
                ],
              ),
      );

  Widget _content(SavedSessionState session) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _section.label,
                    style: AppTypography.display.copyWith(fontSize: 32),
                  ),
                  const Text(
                    'Functional mock prototype · local device state only',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (MediaQuery.sizeOf(context).width >= 760)
              IconButton(
                tooltip: 'Return to student platform',
                onPressed: () => _returnToStudent(session),
                icon: const Icon(Icons.school_outlined),
              ),
            if (MediaQuery.sizeOf(context).width >= 760)
              IconButton(
                tooltip: 'Sign out administrator',
                onPressed: () => _signOut(session),
                icon: const Icon(Icons.logout_rounded),
              ),
          ],
        ),
      ),
      const Divider(height: 1, color: AppColors.border),
      Expanded(
        child: switch (_section) {
          _AdminSection.overview => _overviewContent(session),
          _AdminSection.contributions => _contributionsContent(session),
          _AdminSection.resources => _resourcesContent(session),
          _AdminSection.reports => _reportsContent(session),
          _AdminSection.catalogue => _catalogueContent(session),
        },
      ),
    ],
  );

  Widget _overviewContent(SavedSessionState session) => FutureBuilder(
    future: _overview,
    builder: (context, snapshot) {
      if (snapshot.hasError) return _loadError(snapshot.error, session);
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final data = snapshot.data!;
      final stats = [
        ('Pending contributions', data.pendingContributions),
        ('Approved contributions', data.approvedContributions),
        ('Rejected contributions', data.rejectedContributions),
        ('Published resources', data.publishedResources),
        ('Unresolved reports', data.unresolvedReports),
      ];
      return ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final stat in stats)
                SizedBox(
                  width: MediaQuery.sizeOf(context).width < 560
                      ? double.infinity
                      : 190,
                  child: _StatCard(label: stat.$1, value: stat.$2),
                ),
            ],
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent submissions',
                  style: AppTypography.display.copyWith(fontSize: 27),
                ),
              ),
              TextButton.icon(
                onPressed: () =>
                    setState(() => _section = _AdminSection.contributions),
                icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                label: const Text('Open moderation queue'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (data.recentContributions.isEmpty)
            const _EmptyState('No submissions have been received.')
          else
            for (final entry in data.recentContributions)
              _ContributionSummary(
                entry: entry,
                onTap: () => _openContribution(session, entry),
              ),
        ],
      );
    },
  );

  Widget _contributionsContent(SavedSessionState session) => FutureBuilder(
    future: _contributions,
    builder: (context, snapshot) {
      if (snapshot.hasError) return _loadError(snapshot.error, session);
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final entries = snapshot.data!;
      final filtered =
          entries.where((entry) {
            final offering = session.admin.catalogue.offeringById(
              entry.request.courseId,
            );
            final query = _contributionSearch.trim().toLowerCase();
            final matches =
                query.isEmpty ||
                [
                  entry.request.title,
                  entry.contributorId ?? '',
                  offering?.institution ?? '',
                  offering?.branch ?? '',
                  offering?.subject.title ?? '',
                  offering?.subject.code ?? '',
                  entry.upload.fileName,
                ].any((value) => value.toLowerCase().contains(query));
            return matches &&
                (_contributionStatus == 'all' ||
                    entry.contribution.status.name == _contributionStatus);
          }).toList()..sort(
            (a, b) => b.contribution.submittedAt.compareTo(
              a.contribution.submittedAt,
            ),
          );
      return LayoutBuilder(
        builder: (context, constraints) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: constraints.maxWidth < 520
                      ? constraints.maxWidth
                      : 340,
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search submissions',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                    onChanged: (value) =>
                        setState(() => _contributionSearch = value),
                  ),
                ),
                _filterDropdown(
                  label: 'Review status',
                  value: _contributionStatus,
                  values: const {
                    'all': 'All statuses',
                    'pending': 'Pending',
                    'approved': 'Approved',
                    'rejected': 'Rejected',
                  },
                  onChanged: (value) =>
                      setState(() => _contributionStatus = value),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              const _EmptyState('No contributions match these filters.')
            else if (constraints.maxWidth >= 900)
              _contributionTable(session, filtered)
            else
              for (final entry in filtered)
                _ContributionSummary(
                  entry: entry,
                  onTap: () => _openContribution(session, entry),
                ),
          ],
        ),
      );
    },
  );

  Widget _contributionTable(
    SavedSessionState session,
    List<ContributionEntry> entries,
  ) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: DataTable(
      columns: const [
        DataColumn(label: Text('Resource')),
        DataColumn(label: Text('Contributor')),
        DataColumn(label: Text('Institution / course')),
        DataColumn(label: Text('Type')),
        DataColumn(label: Text('Submitted')),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('')),
      ],
      rows: [
        for (final entry in entries)
          DataRow(
            cells: [
              DataCell(Text(entry.request.title)),
              DataCell(Text(_contributorName(entry))),
              DataCell(Text(_courseLabel(session, entry.request.courseId))),
              DataCell(Text(entry.request.type.name.toUpperCase())),
              DataCell(Text(_date(entry.contribution.submittedAt))),
              DataCell(_StatusBadge(entry.contribution.status.name)),
              DataCell(
                TextButton(
                  onPressed: () => _openContribution(session, entry),
                  child: const Text('Review'),
                ),
              ),
            ],
          ),
      ],
    ),
  );

  Widget _resourcesContent(SavedSessionState session) => StatefulBuilder(
    builder: (context, update) {
      final resources = session.admin.listResources();
      final institutions = {
        for (final resource in resources)
          session.admin.catalogue
                  .offeringById(resource.subjectOfferingId)
                  ?.institution ??
              'Unknown',
      }.toList()..sort();
      final courses = {
        for (final resource in resources)
          session.admin.catalogue
                  .offeringById(resource.subjectOfferingId)
                  ?.subject
                  .title ??
              'Unknown',
      }.toList()..sort();
      final filtered = resources.where((resource) {
        final offering = session.admin.catalogue.offeringById(
          resource.subjectOfferingId,
        );
        return resource.title.toLowerCase().contains(
              _resourceSearch.toLowerCase(),
            ) &&
            (_resourceInstitution == 'all' ||
                offering?.institution == _resourceInstitution) &&
            (_resourceCourse == 'all' ||
                offering?.subject.title == _resourceCourse) &&
            (_resourceType == 'all' || resource.type.name == _resourceType) &&
            (_resourceStatus == 'all' ||
                resource.publicationStatus.name == _resourceStatus);
      }).toList();
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Search resource title',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (value) => setState(() => _resourceSearch = value),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _filterDropdown(
                label: 'Institution',
                value: _resourceInstitution,
                values: {
                  'all': 'All institutions',
                  for (final v in institutions) v: v,
                },
                onChanged: (value) =>
                    setState(() => _resourceInstitution = value),
              ),
              _filterDropdown(
                label: 'Course',
                value: _resourceCourse,
                values: {'all': 'All courses', for (final v in courses) v: v},
                onChanged: (value) => setState(() => _resourceCourse = value),
              ),
              _filterDropdown(
                label: 'Type',
                value: _resourceType,
                values: const {
                  'all': 'All types',
                  'notes': 'Notes',
                  'pyq': 'PYQ',
                  'lab': 'Lab',
                },
                onChanged: (value) => setState(() => _resourceType = value),
              ),
              _filterDropdown(
                label: 'Publication',
                value: _resourceStatus,
                values: const {
                  'all': 'All publication states',
                  'published': 'Published',
                  'unpublished': 'Unpublished',
                },
                onChanged: (value) => setState(() => _resourceStatus = value),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const _EmptyState('No resources match these filters.')
          else
            for (final resource in filtered)
              _ResourceCard(
                resource: resource,
                details: _courseLabel(session, resource.subjectOfferingId),
                canSetTag: session.auth.role?.canAdminister ?? false,
                onPreview: () => _previewResource(session, resource),
                onTogglePublication: () async {
                  final next =
                      resource.publicationStatus ==
                          ResourcePublicationStatus.published
                      ? ResourcePublicationStatus.unpublished
                      : ResourcePublicationStatus.published;
                  try {
                    await session.admin.updatePublication(resource.id, next);
                    if (context.mounted) setState(() {});
                  } catch (error) {
                    if (context.mounted) _showError(context, error);
                  }
                },
                onSetTag: () => _editTag(session, resource),
              ),
        ],
      );
    },
  );

  Widget _reportsContent(SavedSessionState session) => FutureBuilder(
    future: _reports,
    builder: (context, snapshot) {
      if (snapshot.hasError) return _loadError(snapshot.error, session);
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final filtered = snapshot.data!
          .where(
            (report) =>
                _reportStatus == 'all' || report.status.name == _reportStatus,
          )
          .toList();
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _filterDropdown(
            label: 'Report status',
            value: _reportStatus,
            values: const {
              'all': 'All statuses',
              'unresolved': 'Unresolved',
              'resolved': 'Resolved',
              'dismissed': 'Dismissed',
            },
            onChanged: (value) => setState(() => _reportStatus = value),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const _EmptyState('No reports match this filter.')
          else
            for (final report in filtered)
              _ReportCard(
                report: report,
                resource: session.admin
                    .listResources()
                    .where((item) => item.id == report.resourceId)
                    .firstOrNull,
                onResolve: () => _resolveReport(session, report),
              ),
        ],
      );
    },
  );

  Widget _catalogueContent(SavedSessionState session) {
    final admin = session.admin;
    final institutions = admin.catalogue.institutions;
    final offerings = admin.offerings;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const _Notice(
          'Catalogue data is read-only in this prototype. The fixture flattens programme, curriculum, course and syllabus relationships; safe create/update operations cannot be represented without changing stable fixture identities. No catalogue edit controls are exposed.',
        ),
        const SizedBox(height: 16),
        for (final institution in institutions)
          _CatalogueInstitution(
            institution: institution,
            programmes: admin.catalogue.programmes(institution),
            offerings: offerings
                .where((item) => item.institution == institution)
                .toList(),
          ),
      ],
    );
  }

  Widget _filterDropdown({
    required String label,
    required String value,
    required Map<String, String> values,
    required ValueChanged<String> onChanged,
  }) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 150, maxWidth: 260),
    child: DropdownButtonFormField<String>(
      key: ValueKey((label, value)),
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      items: [
        for (final entry in values.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    ),
  );

  Widget _loadError(Object? error, SavedSessionState session) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Could not load this section: $error'),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => _reload(session),
          child: const Text('Retry'),
        ),
      ],
    ),
  );

  Future<void> _openContribution(
    SavedSessionState session,
    ContributionEntry entry,
  ) async {
    final reviewed = await showDialog<bool>(
      context: context,
      builder: (context) =>
          _ContributionReviewDialog(session: session, entry: entry),
    );
    if (reviewed == true && mounted) _reload(session);
  }

  Future<void> _editTag(
    SavedSessionState session,
    AcademicResource resource,
  ) async {
    final controller = TextEditingController(text: resource.adminTag ?? '');
    var clearTag = false;
    final selected = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Administrator display tag'),
        content: TextField(
          controller: controller,
          maxLength: 40,
          decoration: const InputDecoration(
            labelText: 'Optional tag',
            hintText: 'Handwritten, PPT, Solved…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              clearTag = true;
              Navigator.pop(context, true);
            },
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save tag'),
          ),
        ],
      ),
    );
    if (selected == true) {
      try {
        await session.admin.setAdminTag(
          resource.id,
          clearTag ? null : controller.text,
        );
        if (mounted) setState(() {});
      } catch (error) {
        if (mounted) _showError(context, error);
      }
    }
    controller.dispose();
  }

  Future<void> _previewResource(
    SavedSessionState session,
    AcademicResource resource,
  ) async {
    final contributionId =
        resource.documentReference.startsWith('contribution:')
        ? resource.documentReference.substring('contribution:'.length)
        : null;
    final bytes = contributionId == null
        ? null
        : session.contributions.pdfBytesForContribution(contributionId);
    final offering = session.admin.catalogue.offeringById(
      resource.subjectOfferingId,
    );
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850, maxHeight: 700),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resource.title,
                  style: AppTypography.display.copyWith(fontSize: 28),
                ),
                const SizedBox(height: 6),
                Text(
                  '${offering?.institution ?? 'Unknown institution'} · ${offering?.subject.title ?? 'Unknown course'} · ${resource.type.name.toUpperCase()} · ${resource.format}',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: contributionId == null
                        ? PdfViewer(
                            PdfDocumentRefAsset(resource.documentReference),
                          )
                        : bytes == null
                        ? const Center(
                            child: Text(
                              'This contribution PDF is no longer available after restarting the app.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : PdfViewer.data(bytes, sourceName: resource.title),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close preview'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _resolveReport(
    SavedSessionState session,
    ResourceReport report,
  ) async {
    final notes = TextEditingController();
    final decision = await showDialog<ReportStatus>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resolve resource report'),
        content: TextField(
          controller: notes,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Moderator notes (optional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, ReportStatus.dismissed),
            child: const Text('Dismiss'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ReportStatus.resolved),
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
    if (decision != null) {
      try {
        await session.admin.resolveReport(
          report.id,
          status: decision,
          notes: notes.text,
        );
        if (mounted) _reload(session);
      } catch (error) {
        if (mounted) _showError(context, error);
      }
    }
    notes.dispose();
  }

  String _courseLabel(SavedSessionState session, String courseId) {
    final offering = session.admin.catalogue.offeringById(courseId);
    if (offering == null) return courseId;
    return '${offering.institution} · ${offering.subject.title}';
  }

  String _contributorName(ContributionEntry entry) =>
      entry.contributorId == 'codess-demo-student'
      ? 'Demo student'
      : entry.contributorId ?? 'Unknown contributor';

  String _date(DateTime value) =>
      '${value.toLocal().year}-${value.toLocal().month.toString().padLeft(2, '0')}-${value.toLocal().day.toString().padLeft(2, '0')}';

  Future<void> _returnToStudent(SavedSessionState session) async {
    try {
      await session.auth.switchToStudent();
      if (mounted) context.go('/');
    } catch (error) {
      if (mounted) _showError(context, error);
    }
  }

  Future<void> _signOut(SavedSessionState session) async {
    try {
      await session.auth.signOut();
      if (mounted) context.go('/');
    } catch (error) {
      if (mounted) _showError(context, error);
    }
  }
}

class _AdminAccessGate extends StatelessWidget {
  const _AdminAccessGate({required this.session});
  final SavedSessionState session;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 470),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: AppColors.accent,
                    size: 34,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Administrator sign-in',
                    style: AppTypography.display.copyWith(fontSize: 34),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'This demo role is simulated and stored locally. It is not production authentication or a security boundary.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: session.loading
                          ? null
                          : () async {
                              try {
                                await session.auth.signInAsAdministrator();
                              } catch (error) {
                                if (context.mounted) _showError(context, error);
                              }
                            },
                      child: Text(
                        session.loading
                            ? 'Restoring demo state…'
                            : 'Continue as demo administrator',
                      ),
                    ),
                  ),
                  if (session.auth.role != null)
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () async {
                          await session.auth.switchToStudent();
                          if (context.mounted) context.go('/');
                        },
                        child: const Text('Return to student platform'),
                      ),
                    )
                  else
                    TextButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Back to student platform'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value.toString(),
          style: AppTypography.display.copyWith(
            fontSize: 36,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 7),
        Text(label, style: const TextStyle(color: AppColors.muted)),
      ],
    ),
  );
}

class _ContributionSummary extends StatelessWidget {
  const _ContributionSummary({required this.entry, required this.onTap});
  final ContributionEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    child: ListTile(
      onTap: onTap,
      title: Text(entry.request.title),
      subtitle: Text(
        '${entry.upload.fileName} · ${entry.request.type.name.toUpperCase()} · ${entry.contribution.submittedAt.toLocal()}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _StatusBadge(entry.contribution.status.name),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    ),
  );
}

class _ContributionReviewDialog extends StatefulWidget {
  const _ContributionReviewDialog({required this.session, required this.entry});
  final SavedSessionState session;
  final ContributionEntry entry;

  @override
  State<_ContributionReviewDialog> createState() =>
      _ContributionReviewDialogState();
}

class _ContributionReviewDialogState extends State<_ContributionReviewDialog> {
  late final _notes = TextEditingController(
    text: widget.entry.contribution.reviewNotes ?? '',
  );
  bool _working = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _review(ContributionStatus decision) async {
    setState(() => _working = true);
    try {
      await widget.session.admin.reviewContribution(
        widget.entry.contribution.id,
        decision: decision,
        notes: _notes.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => _working = false);
        _showError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final offering = widget.session.admin.catalogue.offeringById(
      entry.request.courseId,
    );
    final bytes = widget.session.contributions.pdfBytesForContribution(
      entry.contribution.id,
    );
    return Dialog(
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900, maxHeight: 760),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Review contribution',
                      style: AppTypography.display.copyWith(fontSize: 30),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close review',
                    onPressed: _working ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(22),
                children: [
                  Text(
                    entry.request.title,
                    style: AppTypography.display.copyWith(fontSize: 32),
                  ),
                  const SizedBox(height: 12),
                  _MetadataGrid(
                    values: {
                      'Contributor':
                          entry.contributorId == 'codess-demo-student'
                          ? 'Demo student'
                          : entry.contributorId ?? 'Unknown',
                      'Institution': offering?.institution ?? 'Unavailable',
                      'Programme': offering?.branch ?? 'Unavailable',
                      'Course':
                          offering?.subject.title ?? entry.request.courseId,
                      'Resource type': entry.request.type.name.toUpperCase(),
                      'Content format': entry.request.format.name,
                      'Submitted': entry.contribution.submittedAt
                          .toLocal()
                          .toString(),
                      'Review status': entry.contribution.status.name,
                      'Rights declaration': entry.request.rightsDeclaration
                          ? 'Confirmed'
                          : 'Not confirmed',
                      'Rights basis': entry.request.rightsBasis,
                      'Syllabus unit': entry.request.unitIds.isEmpty
                          ? 'Not specified'
                          : entry.request.unitIds.join(', '),
                      'Exam year':
                          entry.exam?.year.toString() ?? 'Not applicable',
                      'Exam type': entry.exam?.type ?? 'Not applicable',
                      'Includes solutions': entry.exam?.isSolved == null
                          ? 'Not applicable'
                          : (entry.exam!.isSolved ? 'Yes' : 'No'),
                      'Uploaded file': entry.upload.fileName,
                      'File size': _size(entry.upload.sizeBytes),
                      'Source URL':
                          entry.request.sourceUrl?.toString() ?? 'None',
                    },
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Submitted PDF preview',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (bytes == null)
                    const _Notice(
                      'The uploaded PDF is not retained after restarting the app. Preview and approval are unavailable on this device.',
                    )
                  else
                    SizedBox(
                      height: 330,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: PdfViewer.data(
                          bytes,
                          sourceName: entry.upload.fileName,
                          params: const PdfViewerParams(
                            backgroundColor: AppColors.elevated,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _notes,
                    maxLines: 3,
                    enabled: !_working,
                    decoration: const InputDecoration(
                      labelText: 'Review notes',
                      hintText: 'Feedback retained in the contributor history',
                    ),
                  ),
                  if (entry.contribution.reviewNotes case final notes?)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Previous review notes: $notes',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed:
                        _working ||
                            entry.contribution.status !=
                                ContributionStatus.pending
                        ? null
                        : () => _review(ContributionStatus.rejected),
                    child: const Text('Reject'),
                  ),
                  FilledButton(
                    onPressed:
                        _working ||
                            bytes == null ||
                            entry.contribution.status !=
                                ContributionStatus.pending
                        ? null
                        : () => _review(ContributionStatus.approved),
                    child: Text(_working ? 'Saving…' : 'Approve and publish'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).toStringAsFixed(1)} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
}

class _MetadataGrid extends StatelessWidget {
  const _MetadataGrid({required this.values});
  final Map<String, String> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth < 560
          ? constraints.maxWidth
          : (constraints.maxWidth - 14) / 2;
      return Wrap(
        spacing: 14,
        runSpacing: 13,
        children: [
          for (final item in values.entries)
            SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.key,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(item.value),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({
    required this.resource,
    required this.details,
    required this.canSetTag,
    required this.onPreview,
    required this.onTogglePublication,
    required this.onSetTag,
  });
  final AcademicResource resource;
  final String details;
  final bool canSetTag;
  final VoidCallback onPreview;
  final VoidCallback onTogglePublication;
  final VoidCallback onSetTag;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(
            width: MediaQuery.sizeOf(context).width < 700
                ? MediaQuery.sizeOf(context).width - 100
                : 330,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resource.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  '$details · ${resource.type.name.toUpperCase()} · ${resource.format}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    _StatusBadge(resource.publicationStatus.name),
                    if (resource.adminTag != null)
                      _StatusBadge('Tag: ${resource.adminTag}'),
                  ],
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 6,
            children: [
              TextButton.icon(
                onPressed: onPreview,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                label: const Text('Preview'),
              ),
              if (canSetTag)
                TextButton.icon(
                  onPressed: onSetTag,
                  icon: const Icon(Icons.sell_outlined, size: 17),
                  label: const Text('Edit tag'),
                ),
              OutlinedButton(
                onPressed: onTogglePublication,
                child: Text(
                  resource.publicationStatus ==
                          ResourcePublicationStatus.published
                      ? 'Unpublish'
                      : 'Publish',
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.resource,
    required this.onResolve,
  });
  final ResourceReport report;
  final AcademicResource? resource;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                resource?.title ?? 'Resource ${report.resourceId}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              _StatusBadge(report.status.name),
              Text(
                report.reason,
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(report.description),
          Text(
            'Submitted ${report.submittedAt.toLocal()}',
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          if (report.notes case final notes? when notes.isNotEmpty)
            Text('Moderator notes: $notes'),
          if (report.status == ReportStatus.unresolved)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onResolve,
                child: const Text('Resolve report'),
              ),
            ),
        ],
      ),
    ),
  );
}

class _CatalogueInstitution extends StatelessWidget {
  const _CatalogueInstitution({
    required this.institution,
    required this.programmes,
    required this.offerings,
  });
  final String institution;
  final List<String> programmes;
  final List<SubjectOffering> offerings;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    child: ExpansionTile(
      title: Text(institution),
      subtitle: Text(
        '${programmes.length} programme labels · ${offerings.length} course offerings',
      ),
      children: [
        for (final programme in programmes)
          ListTile(
            dense: true,
            title: Text(programme),
            subtitle: Text(
              offerings
                  .where((item) => item.branch == programme)
                  .map(
                    (item) =>
                        '${item.subject.code} · ${item.subject.title} · Semester ${item.semester}: ${item.syllabus.length} inline syllabus units',
                  )
                  .join('\n'),
            ),
          ),
      ],
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final pending =
        label.toLowerCase().contains('pending') ||
        label.toLowerCase().contains('unresolved') ||
        label.toLowerCase().contains('unpublished');
    final good =
        label.toLowerCase().contains('approved') ||
        label.toLowerCase().contains('published') ||
        label.toLowerCase().contains('resolved');
    final color = pending
        ? AppColors.accent
        : good
        ? const Color(0xff70c99a)
        : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, height: 1.2),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(message, style: const TextStyle(color: AppColors.muted)),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.elevated,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(message, style: const TextStyle(color: AppColors.muted)),
  );
}

void _showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(error.toString())));
}
