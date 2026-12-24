import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/providers/shared_preferences_provider.dart';
import 'core/utils/db_seeder.dart';
import 'features/shared/ui/biometric_lock_gate.dart';
import 'features/shared/ui/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {
    prefs = null;
  }

  // Seed database with mock data if empty
  await DbSeeder.seedIfEmpty();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1968C3),
          primary: const Color(0xFF1968C3),
          surface: const Color(0xFFFAFAFA),
          onSurface: const Color(0xFF09090B),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        textTheme: GoogleFonts.ibmPlexSansTextTheme().copyWith(
          displayLarge: GoogleFonts.ibmPlexSans(
            color: const Color(0xFF09090B),
            fontWeight: FontWeight.bold,
          ),
          bodyLarge: GoogleFonts.ibmPlexSans(
            color: const Color(0xFF09090B),
          ),
        ),
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
      ),
      builder: (context, child) =>
          BiometricLockGate(child: child ?? const SizedBox.shrink()),
      home: const HomeScreen(),
    );
  }
}
