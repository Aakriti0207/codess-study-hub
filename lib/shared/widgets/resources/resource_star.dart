import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/saved/mock_auth.dart';
import '../../../features/saved/saved_session.dart';

class ResourceStar extends StatefulWidget {
  const ResourceStar({super.key, required this.resourceId});
  final String resourceId;

  @override
  State<ResourceStar> createState() => _ResourceStarState();
}

class _ResourceStarState extends State<ResourceStar> {
  bool _working = false;

  Future<void> _toggle(SavedSessionState session) async {
    final id = widget.resourceId;
    setState(() => _working = true);
    try {
      if (session.auth.userId == null &&
          !await showMockLogin(context, session.auth)) {
        return;
      }
      if (!session.mounted) return;
      final user = session.auth.userId;
      if (user == null) return;
      if ((await session.repository.read(user)).contains(id)) {
        await session.repository.remove(user, id);
      } else {
        await session.repository.save(user, id);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update saved resources.')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SavedSession.of(context);
    final saved = session.savedIds.contains(widget.resourceId);
    return IconButton(
      key: ValueKey('star-${widget.resourceId}'),
      tooltip: saved ? 'Remove from saved resources' : 'Save resource',
      isSelected: saved,
      icon: const Icon(Icons.star_outline_rounded),
      selectedIcon: const Icon(Icons.star_rounded, color: AppColors.accent),
      onPressed: _working || session.loading || session.unavailable
          ? null
          : () => _toggle(session),
    );
  }
}
