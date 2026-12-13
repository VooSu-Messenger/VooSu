import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class ClientUpdateGate extends ChangeNotifier {
  ClientUpdateGate(this._prefs);

  static const _dismissedKey = 'client_update_dismissed_build';

  final SharedPreferences _prefs;
  sdk.ClientUpdatePolicy _policy = sdk.ClientUpdatePolicy.current;

  sdk.ClientUpdatePolicy get policy => _policy;

  bool get isRequired => _policy.isRequired;

  bool get showRecommendedBanner {
    if (!_policy.isRecommended) {
      return false;
    }
    return _prefs.getInt(_dismissedKey) != _policy.latestBuild;
  }

  void apply(sdk.ClientUpdatePolicy policy) {
    if (_policy == policy) {
      return;
    }
    _policy = policy;
    notifyListeners();
  }

  Future<void> dismissRecommended() async {
    await _prefs.setInt(_dismissedKey, _policy.latestBuild);
    notifyListeners();
  }
}
