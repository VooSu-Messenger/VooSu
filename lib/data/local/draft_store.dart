import 'dart:async';

class DraftStore {
  final Map<String, String> _drafts = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  Timer? _notifyTimer;
  bool _dirty = false;

  Stream<void> get changes => _changes.stream;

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
    _scheduleNotify();
  }

  void clear(String topicId) {
    if (_drafts.remove(topicId) != null) {
      _scheduleNotify();
    }
  }

  void clearAll() {
    if (_drafts.isEmpty) return;
    _drafts.clear();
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
