import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:voosu/domain/entities/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecureTokenStorage {
  SecureTokenStorage({
    required FlutterSecureStorage secureStorage,
    required this._prefs,
  })  : _secure = secureStorage;

  static const _tokenKey = 'voosu_auth_token';
  static const _userKey = 'voosu_user_id';
  static const _emailKey = 'voosu_user_email';

  final FlutterSecureStorage _secure;
  final SharedPreferences _prefs;

  Future<void> save(Session session) async {
    try {
      await _secure.write(key: _tokenKey, value: session.token);
      if (session.userId != null) {
        await _secure.write(key: _userKey, value: session.userId);
      }
      
      if (session.email != null) {
        await _secure.write(key: _emailKey, value: session.email);
      }
    } catch (_) {
      await _prefs.setString(_tokenKey, session.token);
      if (session.userId != null) {
        await _prefs.setString(_userKey, session.userId!);
      }

      if (session.email != null) {
        await _prefs.setString(_emailKey, session.email!);
      }
    }
  }

  Future<Session?> read() async {
    String? token;
    String? userId;
    String? email;
    
    try {
      token = await _secure.read(key: _tokenKey);
      userId = await _secure.read(key: _userKey);
      email = await _secure.read(key: _emailKey);
    } catch (_) {}
    token ??= _prefs.getString(_tokenKey);
    userId ??= _prefs.getString(_userKey);
    email ??= _prefs.getString(_emailKey);
    if (token == null || token.isEmpty) {
      return null;
    }

    return Session(token: token, userId: userId, email: email);
  }

  Future<void> clear() async {
    try {
      await _secure.delete(key: _tokenKey);
      await _secure.delete(key: _userKey);
      await _secure.delete(key: _emailKey);
    } catch (_) {}
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_userKey);
    await _prefs.remove(_emailKey);
  }
}
