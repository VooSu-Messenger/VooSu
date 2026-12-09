import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:window_manager/window_manager.dart';

bool get isDesktopShell {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

bool get _isLinux => !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

const Size kDesktopMinWindowSize = Size(900, 600);
const Size kDesktopDefaultWindowSize = Size(1280, 720);

//const Size kDesktopMinWindowSize = Size(0, 0);
//const Size kDesktopDefaultWindowSize = Size(1280, 720);

void scheduleDesktopWindowSetup() {
  if (!isDesktopShell) return;
  SchedulerBinding.instance.addPostFrameCallback((_) {
    _applyDesktopWindowOptions();
  });
}

void _applyDesktopWindowOptions() {
  final window = WindowManager.instance.getCurrent();
  if (window == null) return;

  try {
    window.title = 'VooSu';
    window.isResizable = true;

    if (_isLinux) {
      window.titleBarStyle = TitleBarStyle.normal;
      window.hasShadow = true;
    } else {
      window.titleBarStyle = TitleBarStyle.hidden;
      window.hasShadow = true;
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        window.isWindowControlButtonsVisible = true;
        window.setContentUnderTitleBar(true);
      }
      window.backgroundColor = const Color(0xFF1A1D23).toNative();
    }

    if (!window.isVisible) {
      window.show();
    }
  } catch (e, st) {
    debugPrint('Desktop window setup failed: $e\n$st');
  }
}
