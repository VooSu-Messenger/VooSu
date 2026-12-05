import 'package:flutter_test/flutter_test.dart';
import 'package:voosu/app.dart';
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
    await setupServiceLocator(AppConfig.dev());
  });

  testWidgets('splash shows brand', (tester) async {
    await tester.pumpWidget(const VooSuApp());
    expect(find.text('VooSu'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
  });
}
