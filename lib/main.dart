import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'constants/app_constants.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'services/firestore_service.dart';
import 'services/notifications_service.dart';
import 'theme/app_theme.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  await NotificationService.init();

  // Preload splash screen fonts before the first frame renders
  try {
    await GoogleFonts.pendingFonts([
      GoogleFonts.poppins(fontWeight: FontWeight.w800),
      GoogleFonts.greatVibes(fontWeight: FontWeight.w400),
    ]);
  } catch (_) {
    // Proceed even if offline and font falls back
  }

  FirebaseAuth.instance.authStateChanges().listen((User? user) {
    if (user != null) {
      FirestoreService().recordDeviceLogin(
        platform: kIsWeb ? 'Web Browser' : defaultTargetPlatform.name,
      );
      NotificationService.startCrossDevicePopups(appNavigatorKey);
    } else {
      NotificationService.stop();
    }
  });

  runApp(const QuranReflectionJourneyApp());
}

class QuranReflectionJourneyApp extends StatelessWidget {
  const QuranReflectionJourneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const SplashScreen(),
    );
  }
}