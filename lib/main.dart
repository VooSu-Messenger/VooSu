import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:voosu/app.dart';
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/core/desktop/desktop_window.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/data/push/firebase_messaging_background.dart';
import 'package:voosu/data/push/push_notification_service.dart';
import 'package:voosu/generated/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (PushNotificationService.isSupported) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } else {
    debugPrint('FCM skipped on ${defaultTargetPlatform.name}');
  }

  await setupServiceLocator(AppConfig.dev());
  runApp(const VooSuApp());
  scheduleDesktopWindowSetup();
}
