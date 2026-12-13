import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:voosu/core/routing/app_router.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/domain/entities/connection_status.dart';

class PushNotificationService {
  PushNotificationService(this._gateway, {this.isTopicMuted});

  final VooSuSdkGateway _gateway;
  final Future<bool> Function(String topicId)? isTopicMuted;

  FirebaseMessaging? _messaging;

  StreamSubscription<String>? _registeredSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<ConnectionStatus>? _connectionSub;
  String? _pendingFid;
  bool _started = false;

  static bool get isSupported {
    if (kIsWeb) {
      return true;
    }

    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  FirebaseMessaging get _msg {
    return _messaging ??= FirebaseMessaging.instance;
  }

  Future<void> start() async {
    if (_started || !isSupported) {
      return;
    }
    _started = true;

    await _msg.requestPermission(alert: true, badge: true, sound: true);
    await _msg.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    if (!await _ensureApnsReady()) {
      debugPrint('FCM: APNs token not ready yet; will retry on next start');
      _started = false;
      return;
    }

    final initial = await _msg.getInitialMessage();
    if (initial != null) {
      _openFromMessage(initial);
    }

    _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(_openFromMessage);

    _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
      unawaited(_onForegroundMessage(message));
    });

    _registeredSub = _msg.onRegistered.listen((fid) {
      unawaited(_syncFid(fid));
    });

    _connectionSub = _gateway.status.listen((status) {
      if (status == ConnectionStatus.connected && _gateway.isAuthorized) {
        final pending = _pendingFid;
        if (pending != null && pending.isNotEmpty) {
          unawaited(_syncFid(pending));
        } else {
          unawaited(syncFidNow());
        }
      }
    });

    await syncFidNow();
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    final topic = message.data['topic']?.toString().trim() ?? '';
    final muted = topic.isNotEmpty && await _isMuted(topic);
    debugPrint(
      'FCM foreground: messageId=${message.messageId} topic=$topic'
      '${muted ? ' (muted, skipped)' : ''}',
    );
  }

  Future<bool> _isMuted(String topicId) async {
    final check = isTopicMuted;
    if (check == null) return false;
    try {
      return await check(topicId);
    } catch (_) {
      return false;
    }
  }

  Future<void> syncFidNow() async {
    if (!isSupported) {
      return;
    }

    try {
      await _msg.register();
    } catch (e, st) {
      debugPrint('FCM register failed: $e\n$st');
    }
  }

  Future<bool> _ensureApnsReady() async {
    if (defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.macOS) {
      return true;
    }

    for (var i = 0; i < 5; i++) {
      final apns = await _msg.getAPNSToken();
      if (apns != null && apns.isNotEmpty) {
        return true;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }

    return false;
  }

  Future<void> _syncFid(String fid) async {
    final trimmed = fid.trim();
    if (trimmed.isEmpty) {
      return;
    }

    _pendingFid = trimmed;
    if (!_gateway.isConnected || !_gateway.isAuthorized) {
      return;
    }

    try {
      await _gateway.setDeviceToken(trimmed);
      _pendingFid = null;
    } catch (e, st) {
      debugPrint('FCM setDeviceToken (FID) failed: $e\n$st');
    }
  }

  void _openFromMessage(RemoteMessage message) {
    final topic = message.data['topic']?.toString().trim();
    if (topic == null || topic.isEmpty) return;

    void go() {
      appRouter.go('/chat/${Uri.encodeComponent(topic)}');
    }

    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      go();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => go());
    }
  }

  Future<void> dispose() async {
    await _registeredSub?.cancel();
    await _openedSub?.cancel();
    await _foregroundSub?.cancel();
    await _connectionSub?.cancel();
    _registeredSub = null;
    _openedSub = null;
    _foregroundSub = null;
    _connectionSub = null;
    _started = false;
  }
}
