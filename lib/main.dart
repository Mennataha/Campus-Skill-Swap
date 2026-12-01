import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:skillswap/screens/login_screen.dart';
import 'package:skillswap/screens/onboarding_screen.dart';
import 'package:skillswap/screens/signup_screen.dart';

import 'core/theme/app_theme.dart';
import 'features/discovery/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SkillSwapApp());
}

class SkillSwapApp extends StatelessWidget {
  const SkillSwapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkillSwap',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,

      // Temporary Home Screen
      home: OnboardingScreen(),
    );
  }
}
