import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'resource_repository.dart';

abstract interface class SavedResourceRepository implements Listenable {
  Future<Set<String>> read(String userId);
  Future<void> save(String userId, String resourceId);
  Future<void> remove(String userId, String resourceId);
  void dispose();
}

class MockSavedResourceRepository extends ChangeNotifier
    implements SavedResourceRepository {
  MockSavedResourceRepository(this._preferences);

  final Future<SharedPreferences> _preferences;
  final _saved = <String, Set<String>>{};
  Future<void> _pending = Future.value();

  static String _key(String userId) => 'saved-pdfs:$userId';

  @override
  Future<Set<String>> read(String userId) async => {
    for (final id in await _readStored(userId))
      if (const ResourceRepository().approvedById(id) != null) id,
  };

  Future<Set<String>> _readStored(String userId) async {
    final preferences = await _preferences;
    return Set.of(
      _saved.putIfAbsent(
        userId,
        () => preferences.getStringList(_key(userId))?.toSet() ?? {},
      ),
    );
  }

  @override
  Future<void> save(String userId, String resourceId) =>
      _setSaved(userId, resourceId, saved: true);

  @override
  Future<void> remove(String userId, String resourceId) =>
      _setSaved(userId, resourceId, saved: false);

  Future<void> _setSaved(
    String userId,
    String resourceId, {
    required bool saved,
  }) {
    final update = _pending.then((_) async {
      if (saved &&
          const ResourceRepository().approvedById(resourceId) == null) {
        throw StateError('Resource is unavailable');
      }
      final ids = await _readStored(userId);
      final changed = saved ? ids.add(resourceId) : ids.remove(resourceId);
      if (!changed) return;
      if (!await (await _preferences).setStringList(
        _key(userId),
        ids.toList(),
      )) {
        throw StateError('Could not save favourites');
      }
      _saved[userId] = ids;
      if (hasListeners) notifyListeners();
    });
    _pending = update.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return update;
  }
}
