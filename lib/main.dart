import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'core/app_theme.dart';
import 'features/auth/screens/splash_screen.dart';
import 'core/widgets/global_alert_overlay.dart';

import 'package:flutter_stripe/flutter_stripe.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Stripe with your publishable key (Mobile only)
  try {
    if (!kIsWeb) {
      Stripe.publishableKey = "pk_test_your_key_here";
      await Stripe.instance.applySettings();
    }
  } catch (e) {
    debugPrint("Stripe initialization error: $e");
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase initialization error: $e");
  }

  // ─── Ensure auth session persists across browser refreshes ───
  // Flutter Web uses IndexedDB by default (Persistence.LOCAL),
  // but calling this explicitly guarantees the correct behaviour.
  try {
    if (kIsWeb) {
      await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
    }
  } catch (e) {
    debugPrint("Firebase persistence error: $e");
  }

  runApp(const ProviderScope(child: FoodExpressApp()));
}

class FoodExpressApp extends StatelessWidget {
  const FoodExpressApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Food Express',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light, // Forced Light Theme
      home: const SplashScreen(),
      builder: (context, child) {
        return GlobalAlertOverlay(child: child!);
      },
    );
  }
}
