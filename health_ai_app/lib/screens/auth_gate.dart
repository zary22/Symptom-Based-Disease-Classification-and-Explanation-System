import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'signup_screen.dart';
import 'main_shell.dart'; // ← Updated: use MainShell (has bottom nav + drawer)

/// ─────────────────────────────────────────────────────────────────
///  AuthGate  –  Routes user to LoginScreen or MainShell
///              based on Firebase auth state.
/// ─────────────────────────────────────────────────────────────────
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // Still connecting to Firebase
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0A1628),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF0066FF)),
            ),
          );
        }

        // User is logged in → show MainShell (bottom nav + drawer)
        if (snapshot.hasData) {
          return const MainShell();
        }

        // Not logged in → show signup
        return const SignupScreen();
      },
    );
  }
}
