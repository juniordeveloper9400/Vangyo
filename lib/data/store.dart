import 'store_stub.dart' if (dart.library.js_interop) 'store_web.dart' as impl;

/// A tiny key-value store that survives a restart: the browser's localStorage
/// on the web, memory everywhere else (tests).
abstract class KeyValueStore {
  String? read(String key);
  void write(String key, String value);
  void remove(String key);
}

KeyValueStore createStore() => impl.createStore();

/// Keeps everything in memory.
class MemoryStore implements KeyValueStore {
  final Map<String, String> _m = {};

  @override
  String? read(String key) => _m[key];

  @override
  void write(String key, String value) => _m[key] = value;

  @override
  void remove(String key) => _m.remove(key);
}
