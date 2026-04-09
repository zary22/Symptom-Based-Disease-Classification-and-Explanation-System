import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../services/local_storage_service.dart';
import 'symptom_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _user;
  List<Map<String, dynamic>> _recent = [];

  late AnimationController _animCtrl;
  late Animation<double> _fadeIn;

  static const List<Map<String, String>> _healthTips = [
    {
      'tip': 'Drink at least 8 glasses of water daily.',
      'icon': '💧',
    },
    {
      'tip': 'Aim for 7-9 hours of sleep each night.',
      'icon': '😴',
    },
    {
      'tip': 'Walk at least 10,000 steps a day.',
      'icon': '🚶',
    },
    {
      'tip': 'Eat 5 servings of fruits and vegetables daily.',
      'icon': '🥗',
    },
    {
      'tip': 'Take short breaks when working at a screen.',
      'icon': '👁️',
    },
    {
      'tip': 'Practice deep breathing for stress relief.',
      'icon': '🧘',
    },
    {
      'tip': 'Wash your hands regularly to prevent infections.',
      'icon': '🧼',
    },
    {
      'tip': 'Regular health checkups can prevent serious issues.',
      'icon': '🏥',
    },
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeIn = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
    _load();
  }

  Future<void> _load() async {
    final user = await LocalStorageService.getCurrentUser();
    final history = await LocalStorageService.getPredictions();
    if (mounted) {
      setState(() {
        _user = user;
        _recent = history.take(3).toList();
      });
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Map<String, String> get _tip =>
      _healthTips[Random().nextInt(_healthTips.length)];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A1628), Color(0xFF0D2B4E)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeIn,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Top bar ──────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.5),
                              ),
                            ),
                            Text(
                              _user?['name'] ?? 'User',
                              style: GoogleFonts.poppins(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ProfileScreen()),
                        ).then((_) => _load()),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0066FF), Color(0xFF00B4D8)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              (_user?['name'] as String? ?? 'U')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ── Health Tip ────────────────────────────────
                  _tipCard(),

                  const SizedBox(height: 20),

                  // ── Quick Actions ─────────────────────────────
                  Text(
                    "QUICK ACTIONS",
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF7A8BB5),
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      _actionCard(
                        icon: Icons.health_and_safety_rounded,
                        label: "Check\nSymptoms",
                        gradient: const [
                          Color(0xFF0066FF),
                          Color(0xFF00B4D8),
                        ],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const SymptomScreen()),
                        ).then((_) => _load()),
                      ),
                      const SizedBox(width: 12),
                      _actionCard(
                        icon: Icons.history_rounded,
                        label: "View\nHistory",
                        gradient: const [
                          Color(0xFF7B3FE4),
                          Color(0xFF9B6DFF),
                        ],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const HistoryScreen()),
                        ).then((_) => _load()),
                      ),
                      const SizedBox(width: 12),
                      _actionCard(
                        icon: Icons.person_rounded,
                        label: "My\nProfile",
                        gradient: const [
                          Color(0xFF0D7A4E),
                          Color(0xFF00C471),
                        ],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ProfileScreen()),
                        ).then((_) => _load()),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ── Recent Predictions ─────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "RECENT PREDICTIONS",
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF7A8BB5),
                          letterSpacing: 1,
                        ),
                      ),
                      if (_recent.isNotEmpty)
                        GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const HistoryScreen()),
                          ).then((_) => _load()),
                          child: Text(
                            "See All",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0066FF),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_recent.isEmpty) _emptyHistory() else _historyCards(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Health tip card ──────────────────────────────────────────────────────
  Widget _tipCard() {
    final t = _tip;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B3A6B), Color(0xFF0D2B4E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Text(t['icon']!, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Daily Health Tip",
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF00E5FF),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  t['tip']!,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.8),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Action card ─────────────────────────────────────────────────────────
  Widget _actionCard({
    required IconData icon,
    required String label,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: gradient[0].withOpacity(0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 30),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty history ───────────────────────────────────────────────────────
  Widget _emptyHistory() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          Icon(Icons.analytics_outlined,
              size: 42, color: Colors.white.withOpacity(0.15)),
          const SizedBox(height: 10),
          Text(
            "No predictions yet",
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.3),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Check your symptoms to get started",
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.15),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ── History cards ───────────────────────────────────────────────────────
  Widget _historyCards() {
    return Column(
      children: _recent.map((p) {
        final disease = p['predicted_disease'] ?? 'Unknown';
        final conf = ((p['confidence'] ?? 0) as num).toDouble();
        final ts = p['timestamp'] as String?;
        String dateStr = '';
        if (ts != null) {
          try {
            dateStr = DateFormat('MMM d, yyyy · h:mm a')
                .format(DateTime.parse(ts));
          } catch (_) {}
        }

        Color confColor;
        if (conf >= 0.75) {
          confColor = const Color(0xFF1B8A4B);
        } else if (conf >= 0.50) {
          confColor = const Color(0xFFE07B00);
        } else {
          confColor = const Color(0xFFD32F2F);
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF0066FF).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.medical_information_rounded,
                  color: Color(0xFF60AFFF),
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      disease,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (dateStr.isNotEmpty)
                      Text(
                        dateStr,
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: confColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${(conf * 100).toStringAsFixed(0)}%",
                  style: GoogleFonts.poppins(
                    color: confColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
