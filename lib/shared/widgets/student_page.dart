import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../features/saved/mock_auth.dart';
import '../../features/saved/saved_session.dart';

class StudyHeading extends StatelessWidget {
  const StudyHeading(
    this.leading,
    this.accent, {
    super.key,
    this.centered = false,
  });

  final String leading;
  final String accent;
  final bool centered;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: leading,
      children: [
        TextSpan(
          text: accent,
          style: const TextStyle(
            color: AppColors.accent,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    ),
    textAlign: centered ? TextAlign.center : TextAlign.start,
    style: AppTypography.display.copyWith(
      fontSize: MediaQuery.sizeOf(context).width < 600 ? 46 : 62,
      height: 1,
    ),
  );
}

class StudentPage extends StatelessWidget {
  const StudentPage({super.key, required this.child, this.maxWidth = 820});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 30, 18, 40),
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class StudentSurface extends StatelessWidget {
  const StudentSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: AppColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class StudentSignIn extends StatelessWidget {
  const StudentSignIn({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final session = SavedSession.of(context);
    if (session.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return StudentSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => showMockLogin(context, session.auth),
            child: const Text('Sign in or sign up'),
          ),
        ],
      ),
    );
  }
}

class StudySelect<T> extends StatelessWidget {
  const StudySelect({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.required = false,
  });

  final String label;
  final Map<T, String> options;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final bool required;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final option in options.entries)
        DropdownMenuItem(
          value: option.key,
          child: Text(option.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: options.isEmpty ? null : onChanged,
    validator: required
        ? (value) => value == null ? 'Select ${label.toLowerCase()}.' : null
        : null,
  );
}
