import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'profile_screen.dart';

class ExplanationScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  const ExplanationScreen(this.result, {super.key});

  String _label(String s) => s.replaceAll('_', ' ').replaceAll('-', ' ');

  @override
  Widget build(BuildContext context) {
    final shap = result["shap_explanation"] as Map<String, dynamic>?;
    final lime = result["lime_explanation"] as Map<String, dynamic>?;

    if ((shap == null || shap.isEmpty) && (lime == null || lime.isEmpty)) {
      return Scaffold(
        backgroundColor: const Color(0xFFF0F4FF),
        body: Column(
          children: [
            _header(context),
            const Expanded(
              child: Center(
                child: Text(
                  "No explanation data available.",
                  style: TextStyle(color: Color(0xFF9AA5C0)),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Sort SHAP by absolute value, take top 8
    final shapEntries = (shap ?? {}).entries.toList()
      ..sort(
        (a, b) => (b.value as num).abs().compareTo((a.value as num).abs()),
      );
    final topShap = shapEntries.take(8).toList();
    final shapMax = topShap.isNotEmpty
        ? (topShap.first.value as num).abs().toDouble()
        : 1.0;

    // Sort LIME by absolute value, take top 6
    final limeEntries = (lime ?? {}).entries.toList()
      ..sort(
        (a, b) => (b.value as num).abs().compareTo((a.value as num).abs()),
      );
    final topLime = limeEntries.take(6).toList();
    final limeMax = topLime.isNotEmpty
        ? (topLime.first.value as num).abs().toDouble()
        : 1.0;

    // Bar chart groups for SHAP
    final barGroups = topShap.asMap().entries.map((e) {
      final val = (e.value.value as num).toDouble();
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: val.abs(),
            gradient: LinearGradient(
              colors: val >= 0
                  ? [const Color(0xFF5B21FE), const Color(0xFF9B6DFF)]
                  : [const Color(0xFFD32F2F), const Color(0xFFFF6B6B)],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  // ── What is XAI card ──────────────────────────────────────
                  _infoCard(),
                  const SizedBox(height: 14),

                  // ── SHAP bar chart ────────────────────────────────────────
                  if (topShap.isNotEmpty) ...[
                    _shapChartCard(topShap, barGroups, shapMax),
                    const SizedBox(height: 14),
                    _shapListCard(topShap, shapMax),
                    const SizedBox(height: 14),
                  ],

                  // ── LIME card ─────────────────────────────────────────────
                  if (topLime.isNotEmpty) ...[
                    _limeCard(topLime, limeMax),
                    const SizedBox(height: 14),
                  ],

                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
  Widget _header(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A0533), Color(0xFF3D0F7E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "AI Explanation",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    "SHAP & LIME feature importance",
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.45),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.auto_graph_rounded,
                      color: Color(0xFFD4AAFF),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: Color(0xFFD4AAFF),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Info card ────────────────────────────────────────────────────────────────
  Widget _infoCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3D0F7E), Color(0xFF7B3FE4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.psychology_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Explainable AI (XAI)",
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "These charts show which symptoms most influenced the AI's prediction.",
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 12,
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

  // ── SHAP bar chart card ───────────────────────────────────────────────────────
  Widget _shapChartCard(List<MapEntry<String, dynamic>> topShap, List<BarChartGroupData> barGroups, double shapMax) {
    return _card(
      icon: Icons.bar_chart_rounded,
      iconColor: const Color(0xFF7B3FE4),
      iconBg: const Color(0xFFF0E8FF),
      title: "SHAP — Symptom Impact",
      subtitle: "Higher bar = stronger influence on prediction",
      child: SizedBox(
        height: 200,
        child: BarChart(
          BarChartData(
            barGroups: barGroups,
            maxY: shapMax * 1.25,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: shapMax / 4,
              getDrawingHorizontalLine: (_) =>
                  const FlLine(color: Color(0xFFF0F4FF), strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (val, _) {
                    final i = val.toInt();
                    if (i >= topShap.length) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        "${i + 1}",
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF9AA5C0),
                        ),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  getTitlesWidget: (val, _) => Text(
                    val.toStringAsFixed(2),
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: const Color(0xFF9AA5C0),
                    ),
                  ),
                ),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── SHAP list card ────────────────────────────────────────────────────────────
  Widget _shapListCard(List<MapEntry<String, dynamic>> topShap, double shapMax) {
    return _card(
      icon: Icons.format_list_numbered_rounded,
      iconColor: const Color(0xFF7B3FE4),
      iconBg: const Color(0xFFF0E8FF),
      title: "SHAP — Symptom Details",
      subtitle: "Ranked by influence strength",
      child: Column(
        children: topShap.asMap().entries.map<Widget>((e) {
          final isLast = e.key == topShap.length - 1;
          final val = (e.value.value as num).abs().toDouble();
          final ratio = (val / shapMax).clamp(0.0, 1.0);
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0E8FF),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Center(
                    child: Text(
                      "${e.key + 1}",
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF7B3FE4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _label(e.value.key),
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2C3E6B),
                        ),
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFF0ECFF),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF7B3FE4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  val.toStringAsFixed(3),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: const Color(0xFF9AA5C0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── LIME card ─────────────────────────────────────────────────────────────────
  Widget _limeCard(List topLime, double limeMax) {
    return _card(
      icon: Icons.science_rounded,
      iconColor: const Color(0xFF0D7A4E),
      iconBg: const Color(0xFFE3F5EF),
      title: "LIME — Local Explanation",
      subtitle: "Per-symptom contribution to this specific prediction",
      child: Column(
        children: topLime.asMap().entries.map<Widget>((e) {
          final isLast = e.key == topLime.length - 1;
          final val = (e.value.value as num).toDouble();
          final ratio = (val.abs() / limeMax).clamp(0.0, 1.0);
          final isPositive = val >= 0;
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: isPositive
                        ? const Color(0xFFE3F5EF)
                        : const Color(0xFFFFEBEB),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    isPositive
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 14,
                    color: isPositive
                        ? const Color(0xFF0D7A4E)
                        : const Color(0xFFD32F2F),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.value.key.length > 35
                            ? "${e.value.key.substring(0, 35)}..."
                            : e.value.key,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2C3E6B),
                        ),
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFEEF7F3),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isPositive
                                ? const Color(0xFF0D7A4E)
                                : const Color(0xFFD32F2F),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  val.toStringAsFixed(3),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: isPositive
                        ? const Color(0xFF0D7A4E)
                        : const Color(0xFFD32F2F),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Shared card wrapper ───────────────────────────────────────────────────────
  Widget _card({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0A1628),
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF9AA5C0),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
