import 'package:web/web.dart' as web;

import 'store.dart';

KeyValueStore createStore() => _WebStore();

/// localStorage, guarded: it can be blocked (private windows, site settings),
/// in which case the app still works for the current visit.
class _WebStore implements KeyValueStore {
  final MemoryStore _fallback = MemoryStore();

  @override
  String? read(String key) {
    try {
      return web.window.localStorage.getItem(key) ?? _fallback.read(key);
    } catch (_) {
      return _fallback.read(key);
    }
  }

  @override
  void write(String key, String value) {
    _fallback.write(key, value);
    try {
      web.window.localStorage.setItem(key, value);
    } catch (_) {}
  }

  @override
  void remove(String key) {
    _fallback.remove(key);
    try {
      web.window.localStorage.removeItem(key);
    } catch (_) {}
  }
}
