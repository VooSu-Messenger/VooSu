import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:voosu/core/di/service_locator.dart';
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
      final phase = SchedulerBinding.instance.schedulerPhase;
      if (phase == SchedulerPhase.idle ||
          phase == SchedulerPhase.postFrameCallbacks) {
        notifyListeners();
      } else {
        SchedulerBinding.instance.addPostFrameCallback((_) {
          notifyListeners();
        });
      }
    } finally {
      _inFlight = false;
    }
  }
}
