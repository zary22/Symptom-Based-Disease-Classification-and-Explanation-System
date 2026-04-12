import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../screens/profile_screen.dart';
import '../screens/history_screen.dart';
import '../screens/symptom_screen.dart';

/// ─────────────────────────────────────────────────────────────────
///  AppDrawer  –  Global side navigation drawer
///
///  FIX (Logout):  After signOut(), we call
///    Navigator.of(context).pushNamedAndRemoveUntil('/', ...)
///  so the entire back-stack is cleared and AuthGate re-renders
///  the LandingScreen from the root.  Previously the code only
///  called signOut() and relied on the StreamBuilder rebuild, which
///  sometimes failed if the drawer's BuildContext was detached.
/// ─────────────────────────────────────────────────────────────────
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final AuthService auth = AuthService();

    return Drawer(
      backgroundColor: const Color(0xFF0A1628),
      child: SafeArea(
        child: Column(
          children: [
            // ── User header ────────────────────────────────────────
            _DrawerHeader(user: user),

            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 8),

            // ── Main navigation items ──────────────────────────────
            _DrawerItem(
              icon: Icons.home_rounded,
              label: "Home",
              onTap: () => Navigator.of(context)
                ..pop()         // close drawer
                ..popUntil((r) => r.isFirst),
            ),

            _DrawerItem(
              icon: Icons.biotech_rounded,
              label: "Check Symptoms",
              onTap: () {
                Navigator.pop(context); // close drawer
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SymptomScreen()),
                );
              },
            ),

            _DrawerItem(
              icon: Icons.history_rounded,
              label: "My Reports",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                );
              },
            ),

            const Divider(color: Colors.white12, height: 24),

            _DrawerItem(
              icon: Icons.person_rounded,
              label: "Profile",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
            ),

            _DrawerItem(
              icon: Icons.settings_rounded,
              label: "Settings",
              subtitle: "Edit profile & preferences",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
            ),

            const Spacer(),

            const Divider(color: Colors.white12, height: 1),

            // ── Logout ─────────────────────────────────────────────
            _DrawerItem(
              icon: Icons.logout_rounded,
              label: "Logout",
              isDestructive: true,
              onTap: () async {
                // CRITICAL: capture the root navigator BEFORE the drawer
                // context is invalidated by closing it.
                final rootNav = Navigator.of(context, rootNavigator: true);

                // Close the drawer
                Navigator.pop(context);

                // Show confirmation using root navigator's context-less
                // approach: we use a GlobalKey or just pass rootNav.context.
                // Simpler: use the scaffold context directly for the dialog
                // since the drawer pop doesn't invalidate the Scaffold above.
                final confirm = await showDialog<bool>(
                  context: rootNav.context,
                  builder: (dialogCtx) => AlertDialog(
                    backgroundColor: const Color(0xFF0D2B4E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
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
                        color: Colors.white60,
                        fontSize: 14,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogCtx, false),
                        child: Text('Cancel',
                            style:
                                GoogleFonts.poppins(color: Colors.white54)),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(dialogCtx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD32F2F),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text('Sign Out',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            )),
                      ),
                    ],
                  ),
                );

                if (confirm != true) return;

                await auth.signOut();

                // Navigate to auth root — clears entire stack
                rootNav.pushNamedAndRemoveUntil('/', (route) => false);
              },
            ),

            const SizedBox(height: 12),

            Text(
              "Health AI v1.0  •  FYP 2025",
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.2),
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ── Internal widgets ───────────────────────────────────────────────

class _DrawerHeader extends StatelessWidget {
  final User? user;
  const _DrawerHeader({this.user});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: user == null
          ? Future.value(null as dynamic)
          : FirebaseFirestore.instance
              .collection('users')
              .doc(user!.uid)
              .get(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final name = data?['name'] ?? user?.displayName ?? 'User';
        final email = user?.email ?? user?.phoneNumber ?? 'guest@healthai.com';
        final picUrl = data?['profilePic'] ?? '';

        return Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0066FF), Color(0xFF00B4D8)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  image: picUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(picUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: picUrl.isEmpty
                    ? Center(
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'H',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.4),
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool isDestructive;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? const Color(0xFFEF5350) : Colors.white;
    final iconBg = isDestructive
        ? const Color(0xFFD32F2F).withOpacity(0.15)
        : const Color(0xFF0066FF).withOpacity(0.12);
    final iconColor =
        isDestructive ? const Color(0xFFEF5350) : const Color(0xFF00B4D8);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.35),
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withOpacity(0.2),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
