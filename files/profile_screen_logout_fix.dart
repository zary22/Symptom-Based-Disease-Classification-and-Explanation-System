  /// ── FIX: Updated _confirmSignOut in ProfileScreen ────────────────
  ///
  /// Replace the existing _confirmSignOut() method body with this version.
  /// The old code called popUntil(isFirst) AFTER signOut(), but if the
  /// stream fires before navigation, the widget tree can be in an
  /// inconsistent state.  The fix signs out, then forcibly clears the
  /// navigator stack so AuthGate's LandingScreen takes over cleanly.
  ///
  /// HOW TO APPLY:
  ///  1. Open profile_screen.dart
  ///  2. Find the method:  void _confirmSignOut() { ... }
  ///  3. Replace the entire showDialog call inside it with the code below.
  ///─────────────────────────────────────────────────────────────────

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0D2B4E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Sign Out',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out?',
          style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.6),
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // close dialog first

              await _auth.signOut();

              // ── FIX: clear entire stack so AuthGate's LandingScreen
              // renders fresh without any leftover routes underneath.
              if (mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/',
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Sign Out',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
