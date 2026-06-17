import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:bus_app/core/constants/strings.dart';
import 'package:bus_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  setUpAll(() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: 'test-api-key',
            appId: 'test-app-id',
            messagingSenderId: 'test-sender-id',
            projectId: 'test-project-id',
            databaseURL: 'https://test-db-url.firebaseio.com',
          ),
        );
      }
    } catch (e) {
      if (!e.toString().contains('duplicate-app')) {
        rethrow;
      }
    }
  });

  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const TobisAgadirApp());
    // Drain any one-shot entrance animations (flutter_animate uses 0-duration
    // timers internally during initState).
    await tester.pumpAndSettle();

    // Verify that our app launched successfully by looking for the bottom nav bar item.
    expect(find.text(AppStrings.navLines), findsOneWidget);
  });
}
