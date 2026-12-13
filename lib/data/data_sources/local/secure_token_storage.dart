import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voosu/domain/entities/session.dart';

class SecureTokenStorage {
  SecureTokenStorage({
    required FlutterSecureStorage secureStorage,
    required this._prefs,
  }) : _secure = secureStorage;

  static const _tokenKey = 'voosu_auth_token';
  static const _userKey = 'voosu_user_id';
  static const _emailKey = 'voosu_user_email';
  static const _secureTimeout = Duration(seconds: 2);

  final FlutterSecureStorage _secure;
  final SharedPreferences _prefs;

  Future<void> save(Session session) async {
    await _prefs.setString(_tokenKey, session.token);
    if (session.userId != null) {
      await _prefs.setString(_userKey, session.userId!);
    } else {
      await _prefs.remove(_userKey);
    }

    if (session.email != null) {
      await _prefs.setString(_emailKey, session.email!);
    } else {
      await _prefs.remove(_emailKey);
    }

    try {
      await Future.wait([
        _secure.write(key: _tokenKey, value: session.token),
        if (session.userId != null)
          _secure.write(key: _userKey, value: session.userId),
        if (session.email != null)
          _secure.write(key: _emailKey, value: session.email),
      ]).timeout(_secureTimeout);
    } catch (_) {}
  }

  Future<Session?> read() async {
    var token = _prefs.getString(_tokenKey);
    var userId = _prefs.getString(_userKey);
    var email = _prefs.getString(_emailKey);

    if (token == null || token.isEmpty) {
      try {
        final secure = await Future.wait([
          _secure.read(key: _tokenKey),
          _secure.read(key: _userKey),
          _secure.read(key: _emailKey),
        ]).timeout(_secureTimeout);
        token = secure[0];
        userId ??= secure[1];
        email ??= secure[2];
        if (token != null && token.isNotEmpty) {
          await _prefs.setString(_tokenKey, token);
          if (userId != null) {
            await _prefs.setString(_userKey, userId);
          }
          if (email != null) {
            await _prefs.setString(_emailKey, email);
          }
        }
      } catch (_) {}
    }

    if (token == null || token.isEmpty) {
      return null;
    }

    return Session(token: token, userId: userId, email: email);
  }

  bool get hasTokenSync {
    final token = _prefs.getString(_tokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<void> clear() async {
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_userKey);
    await _prefs.remove(_emailKey);
    try {
      await Future.wait([
        _secure.delete(key: _tokenKey),
        _secure.delete(key: _userKey),
        _secure.delete(key: _emailKey),
      ]).timeout(_secureTimeout);
    } catch (_) {}
  }
}
