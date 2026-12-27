import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class E2eIdentityStored {
  E2eIdentityStored({required this.deviceId, required this.seedB64});

  final String deviceId;
  final String seedB64;
}

class E2eTopicStored {
  E2eTopicStored({
    required this.topic,
    required this.keyB64,
    required this.epoch,
    required this.members,
  });

  final String topic;
  final String keyB64;
  final int epoch;
  final List<String> members;
}

/// Identity устройства и ключи topic.
/// Prefs - кэш, secure storage - источник.
class E2eKeyStore {
  E2eKeyStore({
    required FlutterSecureStorage secureStorage,
    required this._prefs,
  }) : _secure = secureStorage;

  static const _identityKey = 'voosu_e2e_identity';
  static const _topicsKey = 'voosu_e2e_topics';
  static const _secureTimeout = Duration(seconds: 2);

  final FlutterSecureStorage _secure;
  final SharedPreferences _prefs;

  Future<E2eIdentityStored?> readIdentity() async {
    final raw = await _read(_identityKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final map = jsonDecode(raw);
      if (map is! Map) {
        return null;
      }
      final deviceId = map['deviceId']?.toString() ?? '';
      final seedB64 = map['seed']?.toString() ?? '';
      if (deviceId.isEmpty || seedB64.isEmpty) {
        return null;
      }
      return E2eIdentityStored(deviceId: deviceId, seedB64: seedB64);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveIdentity({
    required String deviceId,
    required String seedB64,
  }) {
    return _write(
      _identityKey,
      jsonEncode({'deviceId': deviceId, 'seed': seedB64}),
    );
  }

  Future<List<E2eTopicStored>> readTopics() async {
    final raw = await _read(_topicsKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return const [];
      }
      final out = <E2eTopicStored>[];
      decoded.forEach((key, value) {
        if (value is! Map) {
          return;
        }
        final topic = key.toString();
        final keyB64 = value['key']?.toString() ?? '';
        final epoch = int.tryParse('${value['epoch']}') ?? 1;
        final members = <String>[];
        final rawMembers = value['members'];
        if (rawMembers is List) {
          for (final m in rawMembers) {
            final u = m?.toString() ?? '';
            if (u.isNotEmpty) {
              members.add(u);
            }
          }
        }
        if (topic.isEmpty || keyB64.isEmpty) {
          return;
        }
        out.add(
          E2eTopicStored(
            topic: topic,
            keyB64: keyB64,
            epoch: epoch,
            members: members,
          ),
        );
      });
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveTopic({
    required String topic,
    required String keyB64,
    required int epoch,
    required List<String> members,
  }) async {
    final current = await _topicsMap();
    current[topic] = {'key': keyB64, 'epoch': epoch, 'members': members};
    await _write(_topicsKey, jsonEncode(current));
  }

  Future<void> clearTopics() async {
    await _prefs.remove(_topicsKey);
    try {
      await _secure.delete(key: _topicsKey).timeout(_secureTimeout);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _topicsMap() async {
    final raw = await _read(_topicsKey);
    if (raw == null || raw.isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  Future<String?> _read(String key) async {
    var value = _prefs.getString(key);
    if (value != null && value.isNotEmpty) {
      return value;
    }
    try {
      value = await _secure.read(key: key).timeout(_secureTimeout);
      if (value != null && value.isNotEmpty) {
        await _prefs.setString(key, value);
      }
    } catch (_) {}
    return value;
  }

  Future<void> _write(String key, String value) async {
    await _prefs.setString(key, value);
    try {
      await _secure.write(key: key, value: value).timeout(_secureTimeout);
    } catch (_) {}
  }
}
