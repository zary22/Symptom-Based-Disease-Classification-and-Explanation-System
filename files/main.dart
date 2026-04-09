import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'screens/symptom_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const HealthAIApp());
}

class HealthAIApp extends StatelessWidget {
  const HealthAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Health AI",
      theme: ThemeData(
        primaryColor: const Color(0xFF2A7FFF),
      ),
      // ── Named routes ────────────────────────────────────────────
      // '/' is registered so that pushNamedAndRemoveUntil('/', ...)
      // used by the logout flow correctly re-renders AuthGate (which
      // then shows LandingScreen or MainShell based on auth state).
      initialRoute: '/',
      routes: {
        '/': (_) => const AuthGate(),
        '/symptoms': (_) => const SymptomScreen(),
      },
    );
  }
}
