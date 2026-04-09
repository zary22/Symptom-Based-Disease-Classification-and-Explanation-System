import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'landing_screen.dart'; // ← NEW: professional landing page
import 'main_shell.dart';

/// ─────────────────────────────────────────────────────────────────
///  AuthGate  –  Listens to Firebase auth state and routes:
///
///    • Authenticated  →  MainShell  (bottom nav + drawer)
///    • Not authed     →  LandingScreen  (welcome + Get Started)
///
///  Changes from original:
///    • Replaced direct SignupScreen redirect with LandingScreen.
///      Users now see the welcome screen and choose Login or Sign Up.
/// ─────────────────────────────────────────────────────────────────
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // ── Still connecting to Firebase ──────────────────────────
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0A1628),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF0066FF)),
            ),
          );
        }

        // ── Authenticated → app shell ─────────────────────────────
        if (snapshot.hasData && snapshot.data != null) {
          return const MainShell();
        }

        // ── Not authenticated → professional landing screen ────────
        return const LandingScreen();
      },
    );
  }
}
