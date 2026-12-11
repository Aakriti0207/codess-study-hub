import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuth extends ChangeNotifier {
  MockAuth(this._preferences);

  static const _sessionKey = 'mock-study-session';
  static const _demoUser = 'codess-demo-student';
  final Future<SharedPreferences> _preferences;
  String? _userId;
  String? get userId => _userId;

  Future<void> restore() async {
    if ((await _preferences).getBool(_sessionKey) ?? false) {
      _userId = _demoUser;
      if (hasListeners) notifyListeners();
    }
  }

  Future<void> signIn() async {
    if (!await (await _preferences).setBool(_sessionKey, true)) {
      throw StateError('Could not save session');
    }
    _userId = _demoUser;
    if (hasListeners) notifyListeners();
  }

  Future<void> signOut() async {
    if (!await (await _preferences).remove(_sessionKey)) {
      throw StateError('Could not clear session');
    }
    _userId = null;
    if (hasListeners) notifyListeners();
  }
}

Future<bool> showMockLogin(BuildContext context, MockAuth auth) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _LoginDialog(auth: auth),
    ) ??
    false;

class _LoginDialog extends StatefulWidget {
  const _LoginDialog({required this.auth});
  final MockAuth auth;

  @override
  State<_LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<_LoginDialog> {
  bool _working = false;
  bool _error = false;

  Future<void> _continue() async {
    setState(() {
      _working = true;
      _error = false;
    });
    try {
      await widget.auth.signIn();
      if (mounted) Navigator.of(context).pop(true);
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
      title: const Text('Sign in or create an account'),
      content: Text(
        _error
            ? 'The demo session could not be saved. Try again.'
            : 'Continue with the demo student account on this device.',
      ),
      actions: [
        TextButton(
          onPressed: _working ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _working ? null : _continue,
          child: const Text('Continue as demo student'),
        ),
      ],
    ),
  );
}
