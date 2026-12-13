import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:voosu/core/local/local_data_path.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';

class AvatarCache {
  AvatarCache(this._gateway);

  final VooSuSdkGateway _gateway;

  final Map<String, Uint8List> _memory = {};
  final Map<String, Future<Uint8List?>> _inFlight = {};

  final Set<String> _pending = {};
  final _updates = StreamController<String>.broadcast();
  Directory? _dir;

  Stream<String> get updates => _updates.stream;

  Uint8List? peek(String fileId) {
    final id = fileId.trim();
    if (id.isEmpty) {
      return null;
    }

    return _memory[id];
  }

  Future<Uint8List?> get(String fileId) {
    final id = fileId.trim();
    if (id.isEmpty) {
      return Future.value(null);
    }

    final cached = _memory[id];
    if (cached != null) {
      return Future.value(cached);
    }

    return _inFlight[id] ??= _load(id).whenComplete(() => _inFlight.remove(id));
  }

  Future<void> prefetch(Iterable<String> fileIds, {int concurrency = 4}) async {
    final queue = <String>{
      for (final raw in fileIds)
        if (raw.trim().isNotEmpty && !_memory.containsKey(raw.trim()))
          raw.trim(),
    }.toList();
    if (queue.isEmpty) return;

    var next = 0;
    Future<void> worker() async {
      while (next < queue.length) {
        final id = queue[next++];
        try {
          await get(id);
        } catch (_) {
          _pending.add(id);
        }
      }
    }

    final workers = concurrency.clamp(1, queue.length);
    await Future.wait([for (var i = 0; i < workers; i++) worker()]);
  }

  Future<void> retryPending() {
    if (_pending.isEmpty) return Future.value();
    return prefetch(_pending.toList());
  }

  Future<Uint8List?> _load(String id) async {
    final bytes = await _loadOnce(id);
    if (bytes == null) {
      _pending.add(id);
    } else {
      _pending.remove(id);
    }

    return bytes;
  }

  Future<Uint8List?> _loadOnce(String id) async {
    final onDisk = await _readDisk(id);
    if (onDisk != null && onDisk.isNotEmpty) {
      _memory[id] = onDisk;
      _notify(id);
      return onDisk;
    }

    for (var attempt = 0; attempt < 4; attempt++) {
      if (!_gateway.isConnected) {
        return null;
      }

      if (attempt > 0) {
        await Future<void>.delayed(
          Duration(milliseconds: 300 << (attempt - 1)),
        );
        if (!_gateway.isConnected) {
          return null;
        }
      }
      try {
        final bytes = await _gateway.client.downloadFile(id);
        if (bytes.isEmpty) {
          continue;
        }
        await put(id, bytes);
        return bytes;
      } catch (_) {}
    }
    return null;
  }

  Future<void> put(String fileId, Uint8List bytes) async {
    final id = fileId.trim();
    if (id.isEmpty || bytes.isEmpty) {
      return;
    }

    _memory[id] = bytes;
    _notify(id);
    final file = await _file(id);
    if (file == null) {
      return;
    }

    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {
      //
    }
  }

  Future<void> remove(String fileId) async {
    final id = fileId.trim();
    if (id.isEmpty) {
      return;
    }

    _memory.remove(id);
    _pending.remove(id);
    final file = await _file(id);
    if (file == null) {
      return;
    }

    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  void evictMemory(String? fileId) {
    if (fileId == null) {
      _memory.clear();
    } else {
      _memory.remove(fileId.trim());
    }
  }

  Future<void> clearAll() async {
    _memory.clear();
    _inFlight.clear();
    _pending.clear();
    if (kIsWeb) {
      return;
    }

    try {
      final dir = _dir ?? await localAvatarDirectory();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      _dir = null;
    } catch (_) {}
  }

  void _notify(String id) {
    if (!_updates.isClosed) {
      _updates.add(id);
    }
  }

  Future<Uint8List?> _readDisk(String id) async {
    final file = await _file(id);
    if (file == null) {
      return null;
    }

    try {
      if (await file.exists()) return await file.readAsBytes();
    } catch (_) {}
    return null;
  }

  Future<File?> _file(String id) async {
    if (kIsWeb) {
      return null;
    }

    try {
      var dir = _dir;
      if (dir == null) {
        dir = await localAvatarDirectory();
        _dir = dir;
      }

      return File(p.join(dir.path, Uri.encodeComponent(id)));
    } catch (_) {
      return null;
    }
  }
}
