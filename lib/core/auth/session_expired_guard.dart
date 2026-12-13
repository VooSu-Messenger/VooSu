import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/routing/app_router.dart';
import 'package:voosu/domain/usecases/auth/logout.dart';

class SessionExpiredGuard extends ChangeNotifier {
  bool _inFlight = false;

  Future<void> handle() async {
    if (_inFlight) return;
    _inFlight = true;
    try {
      try {
        await getIt<Logout>()();
      } catch (e, st) {
        debugPrint('SessionExpiredGuard logout failed: $e\n$st');
      }
      notifyListeners();
      _goLogin();
    } finally {
      _inFlight = false;
    }
  }

  void _goLogin() {
    void navigate() {
      try {
        appRouter.go('/login');
      } catch (e, st) {
        debugPrint('SessionExpiredGuard navigate failed: $e\n$st');
      }
    }

    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      navigate();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) => navigate());
    }
  }
}
