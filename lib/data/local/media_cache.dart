import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:voosu_sdk/voosu_sdk.dart'
    show DownloadCheckpoint, DownloadResume;
import 'package:voosu/core/local/local_data_path.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';

class MediaCache {
  MediaCache(this._gateway);

  final VooSuSdkGateway _gateway;

  static const _memoryLimit = 24;

  final LinkedHashMap<String, Uint8List> _memory =
      LinkedHashMap<String, Uint8List>();
  final Map<String, Future<Uint8List?>> _inFlight = {};
  Directory? _dir;

  Uint8List? peek(String fileId) {
    final id = fileId.trim();
    if (id.isEmpty) {
      return null;
    }

    final hit = _memory.remove(id);
    if (hit != null) {
      _memory[id] = hit;
    }

    return hit;
  }

  Future<bool> contains(String fileId) async {
    final id = fileId.trim();
    if (id.isEmpty) return false;

    if (_memory.containsKey(id)) return true;

    final file = await _file(id);
    if (file == null) return false;

    try {
      return await file.exists();
    } catch (_) {
      return false;
    }
  }

  Future<Uint8List?> get(
    String fileId, {
    void Function(double fraction)? onProgress,
  }) {
    final id = fileId.trim();
    if (id.isEmpty) return Future.value(null);

    final cached = peek(id);
    if (cached != null) return Future.value(cached);

    return _inFlight[id] ??= _load(
      id,
      onProgress,
    ).whenComplete(() => _inFlight.remove(id));
  }

  Future<Uint8List?> _load(
    String id,
    void Function(double fraction)? onProgress,
  ) async {
    final onDisk = await _readDisk(id);
    if (onDisk != null && onDisk.isNotEmpty) {
      _remember(id, onDisk);
      onProgress?.call(1);
      return onDisk;
    }

    if (!_gateway.isConnected) return null;

    try {
      final resume = await _readResume(id);
      final bytes = await _gateway.client.downloadFile(
        id,
        resume: resume,
        onProgress: (p) => onProgress?.call(p.fraction),
        onPart: (cp) => _saveCheckpoint(id, cp),
      );
      if (bytes.isEmpty) return null;
      await put(id, bytes);
      await _dropPartial(id);
      return bytes;
    } catch (_) {
      return null;
    }
  }

  File? _partFile(File? base) =>
      base == null ? null : File('${base.path}.part');

  File? _metaFile(File? base) =>
      base == null ? null : File('${base.path}.part.meta');

  Future<DownloadResume?> _readResume(String id) async {
    final base = await _file(id);
    final data = _partFile(base);
    final meta = _metaFile(base);
    if (data == null || meta == null) return null;

    try {
      if (!await data.exists() || !await meta.exists()) return null;

      final parts = (await meta.readAsString()).trim().split(':');
      if (parts.length != 2) return null;

      final nextPart = int.tryParse(parts[0]) ?? 0;
      final partSize = int.tryParse(parts[1]) ?? 0;
      if (nextPart <= 0 || partSize <= 0) return null;

      final want = nextPart * partSize;
      final bytes = await data.readAsBytes();
      if (bytes.length < want) {
        await _dropPartial(id);
        return null;
      }
      return DownloadResume(
        bytes: bytes.length == want ? bytes : bytes.sublist(0, want),
        partSize: partSize,
        nextPart: nextPart,
      );
    } catch (_) {
      return null;
    }
  }

  void _saveCheckpoint(String id, DownloadCheckpoint cp) {
    if (kIsWeb) return;
    final dir = _dir;
    if (dir == null) return;
    try {
      final base = File(p.join(dir.path, Uri.encodeComponent(id)));
      final data = File('${base.path}.part');
      final meta = File('${base.path}.part.meta');
      if (cp.isLast) {
        return;
      }

      if (cp.partIndex == 0 || !data.existsSync()) {
        data.writeAsBytesSync(cp.payload, flush: true);
      } else if (data.lengthSync() == cp.partIndex * cp.partSize) {
        data.writeAsBytesSync(cp.payload, mode: FileMode.append, flush: true);
      } else {
        return;
      }

      meta.writeAsStringSync('${cp.nextPart}:${cp.partSize}', flush: true);
    } catch (_) {
      //
    }
  }

  Future<void> _dropPartial(String id) async {
    final base = await _file(id);
    for (final f in [_partFile(base), _metaFile(base)]) {
      try {
        if (f != null && await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  Future<void> put(String fileId, Uint8List bytes) async {
    final id = fileId.trim();
    if (id.isEmpty || bytes.isEmpty) return;

    _remember(id, bytes);
    final file = await _file(id);
    if (file == null) return;
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {
      //
    }
  }

  Future<void> clearAll() async {
    _memory.clear();
    _inFlight.clear();
    if (kIsWeb) return;
    try {
      final dir = _dir ?? await localMediaDirectory();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      _dir = null;
    } catch (_) {}
  }

  void _remember(String id, Uint8List bytes) {
    _memory.remove(id);
    _memory[id] = bytes;
    while (_memory.length > _memoryLimit) {
      _memory.remove(_memory.keys.first);
    }
  }

  Future<Uint8List?> _readDisk(String id) async {
    final file = await _file(id);
    if (file == null) return null;

    try {
      if (await file.exists()) {
        return await file.readAsBytes();
      }
    } catch (_) {}
    return null;
  }

  Future<File?> _file(String id) async {
    if (kIsWeb) return null;

    try {
      var dir = _dir;
      if (dir == null) {
        dir = await localMediaDirectory();
        _dir = dir;
      }
      return File(p.join(dir.path, Uri.encodeComponent(id)));
    } catch (_) {
      return null;
    }
  }
}
