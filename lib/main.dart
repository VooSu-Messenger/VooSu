import 'package:flutter/material.dart';
import 'package:voosu/app.dart';
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/core/di/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupServiceLocator(AppConfig.dev());
  runApp(const VooSuApp());
}
