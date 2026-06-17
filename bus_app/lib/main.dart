import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/strings.dart';
import 'features/main_navigation_page.dart';
import 'firebase_options.dart';
import 'core/data/bus_routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait mode
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar: transparent with white icons (looks great over the orange gradient)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // 1. Initialize Firebase
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('Firebase Initialized New');
    } else {
      debugPrint('Firebase Already Initialized');
    }
  } catch (e) {
    if (e.toString().contains('duplicate-app')) {
      debugPrint('Firebase Duplicate App - ignoring');
    } else {
      debugPrint('FIREBASE INIT ERROR: $e');
    }
  }

  // 2. Ensure anonymous auth is always active
  try {
    final auth = FirebaseAuth.instance;
    debugPrint('Checking Auth State...');

    if (auth.currentUser == null) {
      debugPrint('Attempting Anonymous Auth...');
      try {
        await auth.signInAnonymously();
      } catch (e) {
        // Known Pigeon parsing bug: sign-in succeeds on native side but parsing fails
        if (e.toString().contains('PigeonUserDetails')) {
          debugPrint(
              'Auth: Pigeon parsing bug detected — sign-in likely succeeded.');
        } else {
          rethrow;
        }
      }

      if (auth.currentUser != null) {
        debugPrint('Auth Successful (UID: ${auth.currentUser?.uid})');
      } else {
        debugPrint('Auth: Still not signed in. Waiting for state change...');
      }
    } else {
      debugPrint('Auth Session Active: ${auth.currentUser?.uid}');
    }
  } catch (authError) {
    debugPrint('AUTH ERROR: $authError');
    debugPrint(
        'TIP: Enable "Anonymous" sign-in in Firebase Console → Authentication → Sign-in method');
  }

  // 3. Load routes from Firebase (falls back to hardcoded)
  await loadRoutesFromFirebase();
  // 4. Listen for real-time route changes from admin panel
  listenToRouteChanges();

  runApp(const TobisAgadirApp());
}

class TobisAgadirApp extends StatelessWidget {
  const TobisAgadirApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainNavigationPage(),
    );
  }
}
