import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/contribution.dart';
import '../../data/repositories/academic_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../shared/widgets/student_page.dart';
import '../saved/saved_session.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SavedSession.of(context);
    final user = session.auth.userId;
    return StudentPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StudyHeading('Your ', 'profile.'),
          const SizedBox(height: 26),
          if (user == null)
            const StudentSignIn(
              message: 'Sign in to view your profile and contribution history.',
            )
          else
            _Dashboard(key: ValueKey(user), session: session),
        ],
      ),
    );
  }
}

class _Dashboard extends StatefulWidget {
  const _Dashboard({super.key, required this.session});
  final SavedSessionState session;

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  late var _data = _load();
  bool _signingOut = false;

  Future<(Profile, List<ContributionEntry>)> _load() => (
    widget.session.profiles.getMe(),
    widget.session.contributions.listMine(),
  ).wait;

  Future<void> _edit(Profile profile) async {
    final updated = await showDialog<Profile>(
      context: context,
      builder: (_) =>
          _EditProfile(profile: profile, repository: widget.session.profiles),
    );
    if (updated != null && mounted) _reload();
  }

  void _reload() {
    final next = _load();
    setState(() {
      _data = next;
    });
  }

  Future<void> _logout() async {
    setState(() => _signingOut = true);
    try {
      await widget.session.auth.signOut();
    } catch (_) {
      if (mounted) {
        setState(() => _signingOut = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Could not sign out.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return StudentSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Could not load your profile.'),
              TextButton(onPressed: _reload, child: const Text('Retry')),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final (profile, entries) = snapshot.data!;
      int count(ContributionStatus status) =>
          entries.where((entry) => entry.contribution.status == status).length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.displayName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  profile.email,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 4),
                Text(profile.institutionId ?? 'No institution selected'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton(
                      onPressed: () => _edit(profile),
                      child: const Text('Edit profile'),
                    ),
                    TextButton(
                      onPressed: () => context.go('/saved'),
                      child: const Text('Saved Resources'),
                    ),
                    TextButton(
                      onPressed: _signingOut ? null : _logout,
                      child: const Text('Log out'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final columns = constraints.maxWidth < 550 ? 2 : 4;
              final width =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final (label, value) in [
                    ('Total contributions', entries.length),
                    ('Approved', count(ContributionStatus.approved)),
                    ('Pending', count(ContributionStatus.pending)),
                    ('Contribution points', profile.points),
                  ])
                    SizedBox(
                      width: width,
                      child: StudentSurface(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$value',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            Text(
                              label,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 26),
          Text(
            'My contributions',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          if (entries.isEmpty)
            const Text(
              'Your submissions and moderator feedback will appear here.',
            )
          else
            for (final entry in entries) _ContributionRow(entry),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => context.go('/contributions'),
            child: const Text('Contribute a resource'),
          ),
        ],
      );
    },
  );
}

class _ContributionRow extends StatelessWidget {
  const _ContributionRow(this.entry);
  final ContributionEntry entry;

  @override
  Widget build(BuildContext context) {
    final record = entry.contribution;
    final course = const AcademicRepository().offeringById(
      entry.request.courseId,
    );
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(record.submittedAt.toLocal());
    final status = switch (record.status) {
      ContributionStatus.processing => 'Processing',
      ContributionStatus.pending => 'Pending review',
      ContributionStatus.approved => 'Approved',
      ContributionStatus.rejected => 'Rejected',
      ContributionStatus.withdrawn => 'Withdrawn',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: StudentSurface(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.request.title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (course != null) ...[
                  course.subject.title,
                  course.institution,
                ],
                date,
              ].join(' · '),
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: TextStyle(
                color: record.status == ContributionStatus.pending
                    ? AppColors.accent
                    : AppColors.text,
              ),
            ),
            if (record.reviewNotes case final feedback?) ...[
              const SizedBox(height: 6),
              Text('Moderator feedback: $feedback'),
            ],
          ],
        ),
      ),
    );
  }
}

class _EditProfile extends StatefulWidget {
  const _EditProfile({required this.profile, required this.repository});
  final Profile profile;
  final ProfileRepository repository;

  @override
  State<_EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<_EditProfile> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.displayName);
  late String _institution = widget.profile.institutionId ?? '';
  bool _saving = false;
  bool _error = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final profile = await widget.repository.updateMe(
        ProfileUpdate(
          displayName: _name.text,
          institutionId: _institution.isEmpty ? null : _institution,
        ),
      );
      if (mounted) Navigator.of(context).pop(profile);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: const Text('Edit profile'),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              enabled: !_saving,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Display name'),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Enter a display name.' : null,
            ),
            const SizedBox(height: 12),
            StudySelect<String>(
              label: 'Institution',
              value: _institution,
              options: {
                '': 'No institution',
                for (final name in const AcademicRepository().institutions)
                  name: name,
              },
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _institution = value!),
            ),
            if (_error) const Text('Could not save your profile.'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Save changes'),
        ),
      ],
    ),
  );
}
