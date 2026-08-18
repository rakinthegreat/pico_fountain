import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'screens/setup_screen.dart';
import 'services/analytics_service.dart';
import 'services/notification_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    if (!e.toString().contains('duplicate-app')) {
      print('Firebase initialization failed: $e');
    }
  }

  try {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: 'device@picofountain.com',
      password: 'pico123456'
    );
  } catch (e) {
    print('Firebase Auth failed: $e');
  }

  if (!kIsWeb) {
    await NotificationService().init();
  }

  final prefs = await SharedPreferences.getInstance();
  final String? commPin = prefs.getString('COMM_PIN');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AnalyticsService()),
        ChangeNotifierProvider(create: (_) => ThemeService()),
      ],
      child: PicoFountainApp(initialPin: commPin),
    ),
  );
}

class PicoFountainApp extends StatelessWidget {
  final String? initialPin;
  const PicoFountainApp({super.key, this.initialPin});

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);

    return MaterialApp(
      title: 'Pico Fountain',
      debugShowCheckedModeBanner: false,
      themeMode: themeService.themeMode,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeAnimationDuration: const Duration(milliseconds: 500),
      themeAnimationCurve: Curves.easeInOut,
      home: initialPin == null ? const SetupScreen() : const HomeScreen(),
    );
  }
}
