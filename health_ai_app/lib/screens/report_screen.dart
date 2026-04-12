import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

/// ─────────────────────────────────────────────────────────────────
///  ReportScreen  –  Shows a formatted medical report and
///                   allows the user to download/share as PDF.
///
///  Required packages in pubspec.yaml:
///    pdf: ^3.11.1
///    printing: ^5.12.0
///    intl: ^0.19.0
///
///  Usage (from ResultScreen):
///    Navigator.push(context, MaterialPageRoute(
///      builder: (_) => ReportScreen(result: result, symptoms: symptoms),
///    ));
/// ─────────────────────────────────────────────────────────────────
class ReportScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final List<String> symptoms;

  const ReportScreen({
    super.key,
    required this.result,
    required this.symptoms,
  });

  // ── Getters ───────────────────────────────────────────────────────
  String get disease => result['predicted_disease'] ?? 'Unknown';
  double get confidence =>
      ((result['confidence'] ?? 0.0) as num).toDouble();
  Map get advice => (result['medical_advice'] as Map?) ?? {};
  List get precautions => (advice['precautions'] as List?) ?? [];
  String get doctor => (advice['doctor'] as String?) ?? 'General Physician';
  Map get shap => (result['shap_explanation'] as Map?) ?? {};
  Map get lime => (result['lime_explanation'] as Map?) ?? {};
  String get writtenExplanation =>
      result['written_explanation'] as String? ?? '';

  String _label(String s) =>
      s.replaceAll('_', ' ').replaceAll('-', ' ');

  String get _date =>
      DateFormat('MMMM d, yyyy  •  h:mm a').format(DateTime.now());

  Color get _confColor {
    if (confidence >= 0.75) return const Color(0xFF1B8A4B);
    if (confidence >= 0.50) return const Color(0xFFE07B00);
    return const Color(0xFFD32F2F);
  }

  // ── PDF GENERATION ────────────────────────────────────────────────
  Future<void> _generateAndSharePdf(BuildContext context) async {
    final pdf = pw.Document();

    // Sort SHAP by absolute value (most important first)
    final shapEntries = shap.entries.toList()
      ..sort((a, b) =>
          (b.value as double).abs().compareTo((a.value as double).abs()));

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'HEALTH AI',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue800,
                      ),
                    ),
                    pw.Text(
                      'AI-Powered Disease Prediction Report',
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  _date,
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey500,
                  ),
                ),
              ],
            ),
            pw.Divider(color: PdfColors.blue200),
            pw.SizedBox(height: 4),
          ],
        ),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'This report is for informational purposes only.',
              style: const pw.TextStyle(
                  fontSize: 9, color: PdfColors.grey500),
            ),
            pw.Text(
              'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: const pw.TextStyle(
                  fontSize: 9, color: PdfColors.grey500),
            ),
          ],
        ),
        build: (ctx) => [
          // ── Section 1: Prediction ──────────────────────────────
          _pdfSection(
            title: '1. PREDICTED CONDITION',
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  disease,
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Row(children: [
                  pw.Text('Confidence: ',
                      style: const pw.TextStyle(
                          color: PdfColors.grey600, fontSize: 12)),
                  pw.Text(
                    '${(confidence * 100).toStringAsFixed(1)}%',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 13,
                      color: confidence >= 0.75
                          ? PdfColors.green800
                          : confidence >= 0.50
                              ? PdfColors.orange800
                              : PdfColors.red800,
                    ),
                  ),
                ]),
                pw.SizedBox(height: 4),
                pw.Text(
                  confidence >= 0.75
                      ? 'High Confidence Prediction'
                      : confidence >= 0.50
                          ? 'Moderate Confidence Prediction'
                          : 'Low Confidence — Please Consult a Doctor',
                  style: const pw.TextStyle(
                      fontSize: 11, color: PdfColors.grey600),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 16),

          // ── Section 2: Symptoms ────────────────────────────────
          _pdfSection(
            title: '2. REPORTED SYMPTOMS',
            child: pw.Wrap(
              spacing: 8,
              runSpacing: 6,
              children: symptoms.map((s) {
                return pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.blue50,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(6)),
                    border: pw.Border.all(color: PdfColors.blue200),
                  ),
                  child: pw.Text(
                    _label(s),
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.blue900,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          pw.SizedBox(height: 16),

          // ── Section 3: AI Written Explanation ─────────────────
          if (writtenExplanation.isNotEmpty)
            _pdfSection(
              title: '3. AI EXPLANATION (PLAIN ENGLISH)',
              child: pw.Text(
                writtenExplanation,
                style:
                    const pw.TextStyle(fontSize: 12, color: PdfColors.grey800),
              ),
            ),

          pw.SizedBox(height: 16),

          // ── Section 4: SHAP Explanation ───────────────────────
          if (shapEntries.isNotEmpty)
            _pdfSection(
              title: '4. SHAP FEATURE IMPORTANCE',
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'The following symptoms had the biggest influence on the AI prediction:',
                    style: const pw.TextStyle(
                        fontSize: 11, color: PdfColors.grey600),
                  ),
                  pw.SizedBox(height: 8),
                  ...shapEntries.take(5).map((e) {
                    final pct = ((e.value as double).abs() * 100)
                        .toStringAsFixed(1);
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 5),
                      child: pw.Row(
                        children: [
                          pw.Container(
                            width: 6,
                            height: 6,
                            decoration: const pw.BoxDecoration(
                              color: PdfColors.blue700,
                              shape: pw.BoxShape.circle,
                            ),
                          ),
                          pw.SizedBox(width: 8),
                          pw.Expanded(
                            child: pw.Text(
                              _label(e.key.toString()),
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ),
                          pw.Text(
                            '$pct% influence',
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue800,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),

          pw.SizedBox(height: 16),

          // ── Section 5: Medical Advice ──────────────────────────
          _pdfSection(
            title: '5. MEDICAL ADVICE',
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(children: [
                  pw.Text('Recommended Specialist: ',
                      style: const pw.TextStyle(
                          fontSize: 12, color: PdfColors.grey600)),
                  pw.Text(
                    doctor,
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 13,
                      color: PdfColors.blue900,
                    ),
                  ),
                ]),
                pw.SizedBox(height: 8),
                pw.Text('Precautions:',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.grey700,
                    )),
                pw.SizedBox(height: 4),
                ...precautions.map(
                  (p) => pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 3),
                    child: pw.Row(children: [
                      pw.Text('• ',
                          style: const pw.TextStyle(
                              color: PdfColors.green700)),
                      pw.Expanded(
                        child: pw.Text(
                          p.toString(),
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 24),

          // ── Disclaimer ─────────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.yellow50,
              borderRadius:
                  const pw.BorderRadius.all(pw.Radius.circular(8)),
              border: pw.Border.all(color: PdfColors.yellow700),
            ),
            child: pw.Text(
              '⚠️  DISCLAIMER: This report is generated by an AI model and is '
              'intended for informational purposes only. It is NOT a substitute '
              'for professional medical advice, diagnosis, or treatment. Always '
              'consult a qualified healthcare professional.',
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.brown800,
              ),
            ),
          ),
        ],
      ),
    );

    // Share / print the PDF
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'HealthAI_Report_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  pw.Widget _pdfSection({required String title, required pw.Widget child}) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue600,
            letterSpacing: 0.5,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey50,
            borderRadius:
                const pw.BorderRadius.all(pw.Radius.circular(8)),
            border: pw.Border.all(color: PdfColors.grey200),
          ),
          child: child,
        ),
      ],
    );
  }

  // ── BUILD ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    // Sort SHAP entries by importance
    final shapEntries = shap.entries.toList()
      ..sort((a, b) =>
          (b.value as double).abs().compareTo((a.value as double).abs()));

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
                  // ── Disease card ────────────────────────────────
                  _card(
                    icon: Icons.medical_information_rounded,
                    iconColor: const Color(0xFF0066FF),
                    iconBg: const Color(0xFFE8F0FF),
                    title: "Predicted Condition",
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          disease,
                          style: GoogleFonts.poppins(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0A1628),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              'Confidence: ',
                              style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: const Color(0xFF9AA5C0)),
                            ),
                            Text(
                              '${(confidence * 100).toStringAsFixed(1)}%',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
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
                            minHeight: 8,
                            backgroundColor: const Color(0xFFF0F0F0),
                            valueColor: AlwaysStoppedAnimation(_confColor),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Symptoms ────────────────────────────────────
                  _card(
                    icon: Icons.sick_rounded,
                    iconColor: const Color(0xFFE07B00),
                    iconBg: const Color(0xFFFFF3E0),
                    title: "Reported Symptoms (${symptoms.length})",
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: symptoms.map((s) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFFFCC80),
                            ),
                          ),
                          child: Text(
                            _label(s),
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFFE07B00),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Written AI Explanation ──────────────────────
                  if (writtenExplanation.isNotEmpty)
                    _card(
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
                    ),

                  if (writtenExplanation.isNotEmpty) const SizedBox(height: 14),

                  // ── SHAP Explanation ────────────────────────────
                  if (shapEntries.isNotEmpty)
                    _card(
                      icon: Icons.auto_graph_rounded,
                      iconColor: const Color(0xFF0066FF),
                      iconBg: const Color(0xFFE8F0FF),
                      title: "SHAP: Key Symptom Influence",
                      child: Column(
                        children: shapEntries.take(5).map((e) {
                          final val = (e.value as double).abs();
                          final maxVal = (shapEntries.first.value as double)
                              .abs();
                          final barWidth =
                              maxVal > 0 ? (val / maxVal) : 0.0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _label(e.key.toString()),
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${(val * 100).toStringAsFixed(1)}%',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF0066FF),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: barWidth,
                                    minHeight: 7,
                                    backgroundColor:
                                        const Color(0xFFE8F0FF),
                                    valueColor:
                                        const AlwaysStoppedAnimation(
                                      Color(0xFF0066FF),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                  if (shapEntries.isNotEmpty) const SizedBox(height: 14),

                  // ── Doctor Recommendation ───────────────────────
                  _card(
                    icon: Icons.local_hospital_rounded,
                    iconColor: const Color(0xFF1B8A4B),
                    iconBg: const Color(0xFFE8F5EF),
                    title: "Doctor Recommendation",
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.person_pin_circle_rounded,
                                color: Color(0xFF1B8A4B), size: 20),
                            const SizedBox(width: 8),
                            Text(
                              "Consult a $doctor",
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1B8A4B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Precautions:",
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF4A5568),
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...precautions.map(
                          (p) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.check_circle_outline,
                                    size: 15,
                                    color: Color(0xFF1B8A4B)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    p.toString(),
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: const Color(0xFF4A5568),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Disclaimer ──────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: const Color(0xFFFFD54F)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline_rounded,
                            color: Color(0xFFF9A825), size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "This is an AI prediction for informational purposes only. "
                            "Please consult a qualified doctor for proper diagnosis.",
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: const Color(0xFF5D4037),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
      // ── Download PDF button ──────────────────────────────────────
      bottomNavigationBar: Container(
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
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            onPressed: () => _generateAndSharePdf(context),
            icon: const Icon(Icons.picture_as_pdf_rounded,
                color: Colors.white, size: 20),
            label: Text(
              "Download PDF Report",
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0066FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────
  Widget _header(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A1628), Color(0xFF0D3060)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                    "Medical Report",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _date,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.45),
                      fontSize: 11,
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

  // ── Card wrapper ───────────────────────────────────────────────────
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
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0A1628),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
