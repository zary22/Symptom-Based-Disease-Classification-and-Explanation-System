import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'explanation_screen.dart';
import 'symptom_screen.dart';
import 'profile_screen.dart';
import 'report_screen.dart'; // ← NEW: report generation

/// ─────────────────────────────────────────────────────────────────
///  ResultScreen  –  Updated with:
///    • Written AI explanation card
///    • "Generate Report" button → ReportScreen
/// ─────────────────────────────────────────────────────────────────
class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;

  /// Pass the symptoms list so the report screen can include them.
  final List<String> symptoms;

  const ResultScreen(this.result, {super.key, this.symptoms = const []});

  String get disease => result["predicted_disease"] ?? "Unknown";
  double get confidence =>
      ((result["confidence"] ?? 0.0) as num).toDouble();
  Map get advice => (result["medical_advice"] as Map?) ?? {};
  List get precautions => (advice["precautions"] as List?) ?? [];
  String get doctor => (advice["doctor"] as String?) ?? "General Physician";
  Map get shap => (result["shap_explanation"] as Map?) ?? {};
  List get matched => (result["matched_symptoms"] as List?) ?? [];

  /// NEW: human-readable explanation from backend
  String get writtenExplanation =>
      result["written_explanation"] as String? ?? '';

  Color get _confColor {
    if (confidence >= 0.75) return const Color(0xFF1B8A4B);
    if (confidence >= 0.50) return const Color(0xFFE07B00);
    return const Color(0xFFD32F2F);
  }

  String get _confLabel {
    if (confidence >= 0.75) return "High Confidence";
    if (confidence >= 0.50) return "Moderate Confidence";
    return "Low Confidence";
  }

  IconData get _confIcon {
    if (confidence >= 0.75) return Icons.check_circle_rounded;
    if (confidence >= 0.50) return Icons.info_rounded;
    return Icons.warning_rounded;
  }

  String _label(String s) => s.replaceAll('_', ' ').replaceAll('-', ' ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Column(
                children: [
                  _diseaseCard(),
                  const SizedBox(height: 14),
                  _doctorCard(),
                  const SizedBox(height: 14),
                  _precautionsCard(),

                  // ── Written AI Explanation ──────────────────────
                  if (writtenExplanation.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _writtenExplanationCard(),
                  ],

                  if (matched.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _matchedSymptomsCard(),
                  ],

                  // ── XAI Chart Button ────────────────────────────
                  if (shap.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _xaiButton(context),
                  ],

                  // ── Generate Report Button ──────────────────────
                  const SizedBox(height: 14),
                  _generateReportButton(context),

                  const SizedBox(height: 14),
                  _disclaimer(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _bottomBar(context),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────
  Widget _header(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A1628), Color(0xFF0D3060)],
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
                    "Analysis Complete",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    "AI-powered health prediction",
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.45),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0066FF).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Color(0xFF00B4D8),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Disease card ──────────────────────────────────────────────────────
  Widget _diseaseCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.medical_information_rounded,
                  color: Color(0xFF0066FF),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                "Predicted Condition",
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF9AA5C0),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            disease,
            style: GoogleFonts.poppins(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0A1628),
              height: 1.1,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Confidence",
                style: GoogleFonts.poppins(
                    fontSize: 12, color: const Color(0xFF9AA5C0)),
              ),
              Text(
                "${(confidence * 100).toStringAsFixed(1)}%",
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _confColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: confidence,
              minHeight: 10,
              backgroundColor: const Color(0xFFF0F0F0),
              valueColor: AlwaysStoppedAnimation<Color>(_confColor),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _confColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_confIcon, color: _confColor, size: 16),
                const SizedBox(width: 6),
                Text(
                  _confLabel,
                  style: GoogleFonts.poppins(
                    color: _confColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Written AI explanation card ───────────────────────────────────────
  Widget _writtenExplanationCard() {
    return _card(
      icon: Icons.psychology_rounded,
      iconColor: const Color(0xFF7B3FE4),
      iconBg: const Color(0xFFF3E8FF),
      title: "Why This Prediction?",
      child: Text(
        writtenExplanation,
        style: GoogleFonts.poppins(
          fontSize: 13,
          color: const Color(0xFF2D3748),
          height: 1.6,
        ),
      ),
    );
  }

  // ── Doctor card ───────────────────────────────────────────────────────
  Widget _doctorCard() {
    return _card(
      icon: Icons.local_hospital_rounded,
      iconColor: const Color(0xFF1B8A4B),
      iconBg: const Color(0xFFE8F5EF),
      title: "Recommended Specialist",
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1B8A4B).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.person_pin_circle_rounded,
              color: Color(0xFF1B8A4B),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Consult a",
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: const Color(0xFF9AA5C0)),
                ),
                Text(
                  doctor,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0A1628),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Precautions card ──────────────────────────────────────────────────
  Widget _precautionsCard() {
    return _card(
      icon: Icons.health_and_safety_rounded,
      iconColor: const Color(0xFFE07B00),
      iconBg: const Color(0xFFFFF3E0),
      title: "Precautions",
      child: Column(
        children: precautions.asMap().entries.map((e) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE07B00).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Center(
                    child: Text(
                      "${e.key + 1}",
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFE07B00),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    e.value.toString(),
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: const Color(0xFF4A5568)),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Matched symptoms card ─────────────────────────────────────────────
  Widget _matchedSymptomsCard() {
    return _card(
      icon: Icons.checklist_rounded,
      iconColor: const Color(0xFF0066FF),
      iconBg: const Color(0xFFE8F0FF),
      title: "Matched Symptoms",
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: matched.map<Widget>((s) {
          return Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFBDD0FF)),
            ),
            child: Text(
              _label(s.toString()),
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF0066FF),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── XAI button ────────────────────────────────────────────────────────
  Widget _xaiButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ExplanationScreen(result)),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xFF3D0F7E), Color(0xFF7B3FE4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7B3FE4).withOpacity(0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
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
                Icons.auto_graph_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "View XAI Charts",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    "SHAP & LIME visual explanations",
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white54,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // ── Generate Report button ────────────────────────────────────────────
  Widget _generateReportButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReportScreen(
            result: result,
            symptoms: symptoms,
          ),
        ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xFF0A4B2A), Color(0xFF1B8A4B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B8A4B).withOpacity(0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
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
                Icons.picture_as_pdf_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Generate Medical Report",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    "Download full PDF with all explanations",
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white54,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // ── Disclaimer ────────────────────────────────────────────────────────
  Widget _disclaimer() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD54F)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded,
              color: Color(0xFFF9A825), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "This is an AI-powered prediction for informational purposes only. "
              "It is not a substitute for professional medical advice. "
              "Please consult a qualified doctor for proper diagnosis.",
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF5D4037),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom bar ────────────────────────────────────────────────────────
  Widget _bottomBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text("Back",
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0066FF),
                side: const BorderSide(color: Color(0xFF0066FF)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SymptomScreen()),
                (r) => r.isFirst,
              ),
              icon: const Icon(Icons.refresh_rounded,
                  color: Colors.white, size: 18),
              label: Text(
                "Check Again",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0066FF),
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Card wrapper ──────────────────────────────────────────────────────
  Widget _card({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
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
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0A1628),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
