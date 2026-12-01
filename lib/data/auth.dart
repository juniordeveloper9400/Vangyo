import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'fit.dart';
import 'store.dart';

/// What she tells us so dresses can be matched to her: her height and weight.
class Profile {
  const Profile({this.heightCm, this.weightKg, this.skipped = false});

  final double? heightCm;
  final double? weightKg;

  /// She was asked and chose to skip, so do not ask again.
  final bool skipped;

  bool get hasBody =>
      heightCm != null &&
      weightKg != null &&
      heightCm! >= 120 &&
      heightCm! <= 210 &&
      weightKg! >= 30 &&
      weightKg! <= 180;

  BodyEstimate? get body =>
      hasBody ? BodyEstimate.from(heightCm!, weightKg!) : null;

  /// Whether to ask for her height and weight now.
  bool get shouldAsk => !hasBody && !skipped;

  Map<String, Object?> toJson() => {'h': heightCm, 'w': weightKg, 'k': skipped};

  factory Profile.fromJson(Map<String, Object?> j) => Profile(
    heightCm: (j['h'] as num?)?.toDouble(),
    weightKg: (j['w'] as num?)?.toDouble(),
    skipped: j['k'] == true,
  );
}

class Account {
  Account({
    required this.name,
    required this.email,
    required this.salt,
    required this.hash,
    this.profile = const Profile(),
  });

  final String name;
  final String email;
  final String salt;
  final String hash;
  Profile profile;

  Map<String, Object?> toJson() => {
    'n': name,
    'e': email,
    's': salt,
    'h': hash,
    'p': profile.toJson(),
  };

  factory Account.fromJson(Map<String, Object?> j) => Account(
    name: j['n'] as String,
    email: j['e'] as String,
    salt: j['s'] as String,
    hash: j['h'] as String,
    profile: Profile.fromJson(
      Map<String, Object?>.from(j['p'] as Map? ?? const {}),
    ),
  );
}

/// Accounts and the signed-in shopper. A single app-wide instance, see [auth].
///
/// IMPORTANT: there is no server behind VANGYO yet, so accounts live in this
/// browser only (passwords are salted and hashed, never stored as typed). A
/// shopper's account does not follow them to another phone or browser. For a
/// real launch, swap this class for a hosted sign-in (Firebase, Supabase...)
/// with the same methods.
class AuthModel extends ChangeNotifier {
  AuthModel(this._store) {
    _load();
  }

  static const _accountsKey = 'vangyo.accounts';
  static const _sessionKey = 'vangyo.session';

  final KeyValueStore _store;
  final Map<String, Account> _accounts = {};
  String? _session;

  Account? get user => _session == null ? null : _accounts[_session];
  bool get signedIn => user != null;
  Profile get profile => user?.profile ?? const Profile();

  static final RegExp _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// Creates an account and signs in. Returns an error message, or null.
  String? signUp({
    required String name,
    required String email,
    required String password,
  }) {
    final n = name.trim();
    final e = email.trim().toLowerCase();
    if (n.isEmpty) return 'Please tell us your name.';
    if (!_emailRe.hasMatch(e)) return 'That email does not look right.';
    if (password.length < 6) return 'Use at least 6 characters for the password.';
    if (_accounts.containsKey(e)) {
      return 'There is already an account for that email. Sign in instead.';
    }
    final salt = _randomSalt();
    _accounts[e] = Account(
      name: n,
      email: e,
      salt: salt,
      hash: _hash(salt, password),
    );
    _session = e;
    _save();
    notifyListeners();
    return null;
  }

  /// Signs in. Returns an error message, or null.
  String? signIn({required String email, required String password}) {
    final e = email.trim().toLowerCase();
    final a = _accounts[e];
    if (a == null || a.hash != _hash(a.salt, password)) {
      return 'The email or password is not right.';
    }
    _session = e;
    _save();
    notifyListeners();
    return null;
  }

  void signOut() {
    _session = null;
    _save();
    notifyListeners();
  }

  void saveProfile(Profile p) {
    final a = user;
    if (a == null) return;
    a.profile = p;
    _save();
    notifyListeners();
  }

  /// Forgets everything (tests).
  @visibleForTesting
  void reset() {
    _accounts.clear();
    _session = null;
    _save();
    notifyListeners();
  }

  void _load() {
    try {
      final raw = _store.read(_accountsKey);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, Object?>;
        for (final e in map.entries) {
          _accounts[e.key] = Account.fromJson(
            Map<String, Object?>.from(e.value as Map),
          );
        }
      }
      final s = _store.read(_sessionKey);
      if (s != null && _accounts.containsKey(s)) _session = s;
    } catch (_) {
      _accounts.clear(); // damaged data: start clean rather than crash
      _session = null;
    }
  }

  void _save() {
    _store.write(
      _accountsKey,
      jsonEncode({for (final e in _accounts.entries) e.key: e.value.toJson()}),
    );
    if (_session == null) {
      _store.remove(_sessionKey);
    } else {
      _store.write(_sessionKey, _session!);
    }
  }

  static String _randomSalt() {
    final r = math.Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  /// Salted SHA-256, stretched a few thousand times.
  static String _hash(String salt, String password) {
    var d = sha256.convert(utf8.encode('$salt:$password')).bytes;
    for (var i = 0; i < 4000; i++) {
      d = sha256.convert([...d, ...utf8.encode(salt)]).bytes;
    }
    return base64Url.encode(d);
  }
}

final AuthModel auth = AuthModel(createStore());
