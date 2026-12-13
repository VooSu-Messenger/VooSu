import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voosu/core/local/local_data_path.dart';

class PendingUpload {
  const PendingUpload({
    required this.id,
    required this.topicId,
    required this.fingerprint,
    required this.path,
    required this.mime,
    required this.name,
    required this.createdAt,
    this.head,
    this.attempts = 0,
  });

  final String id;
  final String topicId;
  final String fingerprint;
  final String path;
  final String mime;
  final String name;
  final Map<String, dynamic>? head;
  final DateTime createdAt;
  final int attempts;

  PendingUpload copyWith({int? attempts}) => PendingUpload(
    id: id,
    topicId: topicId,
    fingerprint: fingerprint,
    path: path,
    mime: mime,
    name: name,
    head: head,
    createdAt: createdAt,
    attempts: attempts ?? this.attempts,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'topicId': topicId,
    'fingerprint': fingerprint,
    'path': path,
    'mime': mime,
    'name': name,
    'head': head,
    'createdAt': createdAt.toIso8601String(),
    'attempts': attempts,
  };

  static PendingUpload? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString() ?? '';
    final path = raw['path']?.toString() ?? '';
    final topicId = raw['topicId']?.toString() ?? '';
    final fingerprint = raw['fingerprint']?.toString() ?? '';
    if (id.isEmpty || path.isEmpty || topicId.isEmpty || fingerprint.isEmpty) {
      return null;
    }
    final head = raw['head'];
    return PendingUpload(
      id: id,
      topicId: topicId,
      fingerprint: fingerprint,
      path: path,
      mime: raw['mime']?.toString() ?? 'application/octet-stream',
      name: raw['name']?.toString() ?? '',
      head: head is Map ? Map<String, dynamic>.from(head) : null,
      createdAt:
          DateTime.tryParse(raw['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      attempts: (raw['attempts'] as num?)?.toInt() ?? 0,
    );
  }
}

class PendingUploadStore {
  PendingUploadStore(this._prefs);

  static const _prefsKey = 'pending_uploads_v1';
  static const maxAttempts = 3;
  static const maxAge = Duration(hours: 24);

  final SharedPreferences _prefs;

  List<PendingUpload> list() {
    final raw = _prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [for (final e in decoded) ?PendingUpload.fromJson(e)];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _save(List<PendingUpload> items) => _prefs.setString(
    _prefsKey,
    jsonEncode([for (final i in items) i.toJson()]),
  );

  Future<PendingUpload?> add({
    required String id,
    required String topicId,
    required String fingerprint,
    required Uint8List bytes,
    required String mime,
    required String name,
    Map<String, dynamic>? head,
  }) async {
    if (kIsWeb) return null;
    try {
      final root = await localDataRoot();
      final dir = Directory(p.join(root.path, 'pending_uploads'));
      if (!await dir.exists()) await dir.create(recursive: true);
      final file = File(p.join(dir.path, id));
      await file.writeAsBytes(bytes, flush: true);
      final item = PendingUpload(
        id: id,
        topicId: topicId,
        fingerprint: fingerprint,
        path: file.path,
        mime: mime,
        name: name,
        head: head,
        createdAt: DateTime.now(),
      );
      final items = list().where((e) => e.id != id).toList()..add(item);
      await _save(items);
      return item;
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> readBytes(PendingUpload item) async {
    try {
      final file = File(item.path);
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> bumpAttempts(PendingUpload item) async {
    final items = [
      for (final e in list())
        if (e.id == item.id) e.copyWith(attempts: e.attempts + 1) else e,
    ];
    await _save(items);
  }

  Future<void> remove(String id) async {
    final items = list();
    final match = items.where((e) => e.id == id).toList();
    await _save(items.where((e) => e.id != id).toList());
    for (final item in match) {
      try {
        final f = File(item.path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  bool isStale(PendingUpload item) =>
      item.attempts >= maxAttempts ||
      DateTime.now().difference(item.createdAt) > maxAge;
}
