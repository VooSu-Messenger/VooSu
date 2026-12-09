import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class ChatFolder {
  const ChatFolder({
    required this.id,
    required this.name,
    this.topicIds = const {},
  });

  final String id;
  final String name;
  final Set<String> topicIds;

  ChatFolder copyWith({
    String? name,
    Set<String>? topicIds,
  }) {
    return ChatFolder(
      id: id,
      name: name ?? this.name,
      topicIds: topicIds ?? this.topicIds,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'topicIds': topicIds.toList(growable: false),
      };

  factory ChatFolder.fromJson(Map<String, dynamic> json) {
    final rawIds = json['topicIds'];
    final ids = <String>{};
    if (rawIds is List) {
      for (final item in rawIds) {
        final id = item?.toString().trim() ?? '';
        if (id.isNotEmpty) ids.add(id);
      }
    }
    return ChatFolder(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      topicIds: ids,
    );
  }
}

class ChatFoldersStore {
  ChatFoldersStore(this._prefs) {
    _load();
  }

  static const allId = 'all';
  static const _key = 'voosu_chat_folders_v2';
  static const _selectedKey = 'voosu_chat_folder_selected_v2';

  static const _exampleFolders = <ChatFolder>[
    ChatFolder(id: 'example_work', name: 'Работа'),
    ChatFolder(id: 'example_personal', name: 'Личное'),
  ];

  final SharedPreferences _prefs;
  final _uuid = const Uuid();
  final _changes = StreamController<void>.broadcast();

  List<ChatFolder> _folders = const [];
  String _selectedId = allId;

  Stream<void> get changes => _changes.stream;

  List<ChatFolder> get folders => List.unmodifiable(_folders);

  String get selectedId => _selectedId;

  void _load() {
    final raw = _prefs.getString(_key);
    var seeded = false;
    if (raw == null) {
      _folders = List<ChatFolder>.of(_exampleFolders);
      seeded = true;
    } else if (raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _folders = decoded
              .whereType<Map>()
              .map((e) => ChatFolder.fromJson(Map<String, dynamic>.from(e)))
              .where((f) => f.id.isNotEmpty && f.name.trim().isNotEmpty)
              .toList(growable: false);
        }
      } catch (_) {
        _folders = List<ChatFolder>.of(_exampleFolders);
        seeded = true;
      }
    }
    final selected = _prefs.getString(_selectedKey);
    if (selected != null &&
        (selected == allId || _folders.any((f) => f.id == selected))) {
      _selectedId = selected;
    } else {
      _selectedId = allId;
    }
    if (seeded) {
      final payload = jsonEncode(
        _folders.map((f) => f.toJson()).toList(growable: false),
      );
      _prefs.setString(_key, payload);
      _prefs.setString(_selectedKey, _selectedId);
    }
  }

  Future<void> _persist() async {
    final payload = jsonEncode(
      _folders.map((f) => f.toJson()).toList(growable: false),
    );
    await _prefs.setString(_key, payload);
    await _prefs.setString(_selectedKey, _selectedId);
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> select(String id) async {
    if (id != allId && !_folders.any((f) => f.id == id)) return;
    if (_selectedId == id) return;
    _selectedId = id;
    await _prefs.setString(_selectedKey, _selectedId);
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<ChatFolder> create(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw StateError('Введите название папки');
    }
    if (trimmed.runes.length > 32) {
      throw StateError('Слишком длинное название');
    }
    if (_folders.any((f) => f.name.toLowerCase() == trimmed.toLowerCase())) {
      throw StateError('Папка с таким названием уже есть');
    }
    final folder = ChatFolder(id: _uuid.v4(), name: trimmed);
    _folders = [..._folders, folder];
    await _persist();
    return folder;
  }

  Future<void> rename(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw StateError('Введите название папки');
    }
    if (trimmed.runes.length > 32) {
      throw StateError('Слишком длинное название');
    }
    final index = _folders.indexWhere((f) => f.id == id);
    if (index < 0) return;
    if (_folders.any(
      (f) => f.id != id && f.name.toLowerCase() == trimmed.toLowerCase(),
    )) {
      throw StateError('Папка с таким названием уже есть');
    }
    final next = [..._folders];
    next[index] = next[index].copyWith(name: trimmed);
    _folders = next;
    await _persist();
  }

  Future<void> delete(String id) async {
    _folders = _folders.where((f) => f.id != id).toList(growable: false);
    if (_selectedId == id || _folders.isEmpty) {
      _selectedId = allId;
    }
    await _persist();
  }

  Future<void> setChatInFolder({
    required String folderId,
    required String topicId,
    required bool included,
  }) async {
    final index = _folders.indexWhere((f) => f.id == folderId);
    if (index < 0) return;
    final folder = _folders[index];
    final nextIds = {...folder.topicIds};
    if (included) {
      nextIds.add(topicId);
    } else {
      nextIds.remove(topicId);
    }
    final next = [..._folders];
    next[index] = folder.copyWith(topicIds: nextIds);
    _folders = next;
    await _persist();
  }

  bool containsChat(String folderId, String topicId) {
    for (final folder in _folders) {
      if (folder.id == folderId) {
        return folder.topicIds.contains(topicId);
      }
    }
    return false;
  }
}
