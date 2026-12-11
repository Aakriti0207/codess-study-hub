import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'academic_repository.dart';
import 'contribution_repository.dart';

class Profile {
  const Profile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.avatarUrl,
    required this.institutionId,
    required this.points,
  });

  final String id;
  final String email;
  final String displayName;
  final Uri? avatarUrl;
  final String? institutionId;
  final int points;
}

/// The profile editor always sends both editable fields, including null to clear.
class ProfileUpdate {
  const ProfileUpdate({required this.displayName, required this.institutionId});

  final String displayName;
  final String? institutionId;
}

abstract interface class ProfileRepository {
  Future<Profile> getMe();
  Future<Profile> updateMe(ProfileUpdate update);
}

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(
    this._preferences,
    this._currentUser,
    this._contributions,
  );

  final Future<SharedPreferences> _preferences;
  final String? Function() _currentUser;
  final ContributionRepository _contributions;

  String get _user =>
      _currentUser() ?? (throw StateError('Sign in to view your profile.'));

  @override
  Future<Profile> getMe() async {
    final user = _user;
    final preferences = await _preferences;
    if (_user != user) throw StateError('The active session changed.');
    final stored = preferences.getString('student-profile:$user');
    final data = stored == null
        ? <String, dynamic>{}
        : jsonDecode(stored) as Map<String, dynamic>;
    final points = await _contributions.pointsMine();
    if (_user != user) throw StateError('The active session changed.');
    return Profile(
      id: user,
      email: 'student@example.invalid',
      displayName: data['displayName'] as String? ?? 'Demo student',
      avatarUrl: null,
      institutionId: data['institutionId'] as String?,
      points: points,
    );
  }

  @override
  Future<Profile> updateMe(ProfileUpdate update) async {
    final user = _user;
    final displayName = update.displayName.trim();
    final institutionId = update.institutionId;
    if (displayName.isEmpty ||
        (institutionId != null &&
            !const AcademicRepository().institutions.contains(institutionId))) {
      throw const FormatException(
        'Enter a display name and a valid institution.',
      );
    }
    final preferences = await _preferences;
    if (_user != user) throw StateError('The active session changed.');
    if (!await preferences.setString(
      'student-profile:$user',
      jsonEncode({'displayName': displayName, 'institutionId': institutionId}),
    )) {
      throw StateError('Could not save the profile.');
    }
    return getMe();
  }
}
