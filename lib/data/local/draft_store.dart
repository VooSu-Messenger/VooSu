import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class DraftStore {
  DraftStore(this._prefs) {
    _load();
  }

  static const _prefsKey = 'chat_drafts_v1';

  final SharedPreferences _prefs;
  final Map<String, String> _drafts = {};
  Timer? _persistTimer;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  Timer? _notifyTimer;
  bool _dirty = false;

  Stream<void> get changes => _changes.stream;

  void _load() {
    final raw = _prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      decoded.forEach((key, value) {
        if (key is String && value is String && value.isNotEmpty) {
          _drafts[key] = value;
        }
      });
    } catch (_) {
      //
    }
  }

  void _schedulePersist() {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 500), flush);
  }

  Future<void> flush() async {
    _persistTimer?.cancel();
    _persistTimer = null;
    if (_drafts.isEmpty) {
      await _prefs.remove(_prefsKey);
      return;
    }
    await _prefs.setString(_prefsKey, jsonEncode(_drafts));
  }

  String? get(String topicId) {
    final text = _drafts[topicId];
    if (text == null || text.isEmpty) return null;
    return text;
  }

  void set(String topicId, String text) {
    final trimmed = text;
    if (trimmed.isEmpty) {
      clear(topicId);
      return;
    }
    if (_drafts[topicId] == trimmed) return;
    _drafts[topicId] = trimmed;
    _schedulePersist();
    _scheduleNotify();
  }

  void clear(String topicId) {
    if (_drafts.remove(topicId) != null) {
      _schedulePersist();
      _scheduleNotify();
    }
  }

  void clearAll() {
    if (_drafts.isEmpty) return;
    _drafts.clear();
    unawaited(flush());
    _scheduleNotify();
  }

  void _scheduleNotify() {
    _dirty = true;
    if (_notifyTimer?.isActive ?? false) return;
    _notifyTimer = Timer(const Duration(milliseconds: 280), () {
      if (!_dirty || _changes.isClosed) return;
      _dirty = false;
      _changes.add(null);
    });
  }
}
