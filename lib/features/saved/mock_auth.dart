import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/mock_role.dart';

class MockAuth extends ChangeNotifier {
  MockAuth(this._preferences);

  static const _sessionKey = 'mock-study-session';
  static const _roleKey = 'mock-study-role';
  static const _demoUser = 'codess-demo-student';
  static const _demoAdmin = 'codess-demo-administrator';
  final Future<SharedPreferences> _preferences;
  String? _userId;
  MockRole? _role;
  String? get userId => _role == MockRole.student ? _userId : null;
  String? get principalId => _userId;
  MockRole? get role => _role;

  Future<void> restore() async {
    if ((await _preferences).getBool(_sessionKey) ?? false) {
      final preferences = await _preferences;
      final roleName = preferences.getString(_roleKey);
      _role = roleName == MockRole.administrator.name
          ? MockRole.administrator
          : roleName == MockRole.moderator.name
          ? MockRole.moderator
          : MockRole.student;
      _userId = _role == MockRole.student ? _demoUser : _demoAdmin;
      if (hasListeners) notifyListeners();
    }
  }

  Future<void> signIn() async {
    await _setRole(MockRole.student);
  }

  Future<void> signInAsAdministrator() async {
    await _setRole(MockRole.administrator);
  }

  Future<void> switchToStudent() async {
    await _setRole(MockRole.student);
  }

  Future<void> _setRole(MockRole role) async {
    final preferences = await _preferences;
    if (!await preferences.setBool(_sessionKey, true) ||
        !await preferences.setString(_roleKey, role.name)) {
      throw StateError('Could not save demo session');
    }
    _role = role;
    _userId = role == MockRole.student ? _demoUser : _demoAdmin;
    if (hasListeners) notifyListeners();
  }

  Future<void> signOut() async {
    final preferences = await _preferences;
    if (!await preferences.remove(_sessionKey) ||
        !await preferences.remove(_roleKey)) {
      throw StateError('Could not clear session');
    }
    _userId = null;
    _role = null;
    if (hasListeners) notifyListeners();
  }
}

/// Returns true when the caller can resume an action as a student.
Future<bool> showMockLogin(BuildContext context, MockAuth auth) async {
  final router = GoRouter.of(context);
  final role = await showDialog<MockRole>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _LoginDialog(auth: auth),
  );
  if (role == MockRole.administrator) router.go('/admin');
  return role == MockRole.student;
}

class _LoginDialog extends StatefulWidget {
  const _LoginDialog({required this.auth});
  final MockAuth auth;

  @override
  State<_LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<_LoginDialog> {
  MockRole _role = MockRole.student;
  bool _working = false;
  bool _error = false;

  Future<void> _continue() async {
    setState(() {
      _working = true;
      _error = false;
    });
    try {
      if (_role == MockRole.administrator) {
        await widget.auth.signInAsAdministrator();
      } else {
        await widget.auth.signIn();
      }
      if (mounted) Navigator.of(context).pop(_role);
    } catch (_) {
      if (mounted) {
        setState(() {
          _working = false;
          _error = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_working,
    child: AlertDialog(
      title: const Text('Demo sign-in'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Authentication is simulated on this device.'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final role in [MockRole.student, MockRole.administrator])
                ChoiceChip(
                  label: Text(
                    role == MockRole.student ? 'Student' : 'Administrator',
                  ),
                  selected: _role == role,
                  onSelected: _working
                      ? null
                      : (_) => setState(() => _role = role),
                ),
            ],
          ),
          if (_error) ...[
            const SizedBox(height: 12),
            const Text('The demo session could not be saved. Try again.'),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _working ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _working ? null : _continue,
          child: Text(
            _role == MockRole.student
                ? 'Continue as demo student'
                : 'Continue as demo administrator',
          ),
        ),
      ],
    ),
  );
}
