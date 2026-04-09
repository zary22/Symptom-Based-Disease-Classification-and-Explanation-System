// ignore_for_file: avoid_web_libraries_in_flutter

import 'dart:convert';
import 'package:universal_html/html.dart' as html;
import 'package:intl/intl.dart';

class ReportService {
  /// Generates an HTML report and triggers a browser download.
  static void downloadReport({
    required Map<String, dynamic> result,
    String userName = '',
  }) {
    final disease = result['predicted_disease'] ?? 'Unknown';
    final confidence = ((result['confidence'] ?? 0) as num).toDouble();
    final advice = result['medical_advice'] as Map? ?? {};
    final precautions = (advice['precautions'] as List?) ?? [];
    final doctor = (advice['doctor'] as String?) ?? 'General Physician';
    final shap = result['shap_explanation'] as Map? ?? {};
    final lime = result['lime_explanation'] as Map? ?? {};
    final now = DateFormat('MMMM d, yyyy · h:mm a').format(DateTime.now());

    // Build precautions HTML
    final precautionItems =
        precautions.map((p) => '<li>$p</li>').join('\n            ');

    // Build SHAP rows
    final shapRows = shap.entries.map((e) {
      final name = e.key.toString().replaceAll('_', ' ');
      final val = (e.value as num).toDouble();
      return '''
            <tr>
              <td>${name}</td>
              <td style="text-align:right;font-weight:700;color:${val >= 0 ? '#5B21FE' : '#D32F2F'}">${val.toStringAsFixed(4)}</td>
            </tr>''';
    }).join('\n');

    // Build LIME rows
    final limeRows = lime.entries.map((e) {
      final val = (e.value as num).toDouble();
      return '''
            <tr>
              <td>${e.key}</td>
              <td style="text-align:right;font-weight:700;color:${val >= 0 ? '#0D7A4E' : '#D32F2F'}">${val.toStringAsFixed(4)}</td>
            </tr>''';
    }).join('\n');

    final confColor = confidence >= 0.75
        ? '#1B8A4B'
        : confidence >= 0.5
            ? '#E07B00'
            : '#D32F2F';

    final htmlContent = '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>Health AI Report - $disease</title>
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background: #f0f4ff; color: #2C3E6B; padding: 40px; }
    .container { max-width: 700px; margin: 0 auto; }
    .header { background: linear-gradient(135deg, #0A1628, #0D3060); color: white; padding: 32px; border-radius: 20px; margin-bottom: 20px; }
    .header h1 { font-size: 24px; margin-bottom: 4px; }
    .header p { opacity: 0.6; font-size: 13px; }
    .card { background: white; border-radius: 18px; padding: 24px; margin-bottom: 16px; box-shadow: 0 4px 14px rgba(0,0,0,0.05); }
    .card h2 { font-size: 16px; margin-bottom: 14px; color: #0A1628; }
    .disease-name { font-size: 28px; font-weight: 800; color: #0A1628; margin: 10px 0; }
    .conf-bar { height: 10px; background: #f0f0f0; border-radius: 5px; margin: 10px 0; overflow: hidden; }
    .conf-fill { height: 100%; border-radius: 5px; }
    table { width: 100%; border-collapse: collapse; }
    td { padding: 8px 0; border-bottom: 1px solid #f0f4ff; font-size: 14px; }
    .doctor-card { background: linear-gradient(135deg, #0066FF, #0040CC); color: white; border-radius: 18px; padding: 20px; margin-bottom: 16px; }
    .doctor-card h3 { font-size: 11px; opacity: 0.6; text-transform: uppercase; }
    .doctor-card p { font-size: 20px; font-weight: 800; margin-top: 4px; }
    ul { padding-left: 18px; }
    li { padding: 4px 0; font-size: 14px; }
    .disclaimer { background: #FFF8E1; border: 1px solid #FFD54F; border-radius: 14px; padding: 14px; font-size: 12px; color: #5D4037; margin-top: 16px; }
    .footer { text-align: center; margin-top: 20px; font-size: 12px; color: #9AA5C0; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>🏥 Health AI Report</h1>
      <p>Generated on $now${userName.isNotEmpty ? ' · For: $userName' : ''}</p>
    </div>

    <div class="card">
      <h2>🔬 Predicted Condition</h2>
      <div class="disease-name">$disease</div>
      <div style="display:flex;justify-content:space-between;font-size:13px;margin-top:10px;">
        <span>Confidence</span>
        <span style="font-weight:800;color:$confColor">${(confidence * 100).toStringAsFixed(1)}%</span>
      </div>
      <div class="conf-bar"><div class="conf-fill" style="width:${(confidence * 100).toStringAsFixed(0)}%;background:$confColor;"></div></div>
    </div>

    <div class="doctor-card">
      <h3>Recommended Specialist</h3>
      <p>$doctor</p>
    </div>

    ${precautions.isNotEmpty ? '''
    <div class="card">
      <h2>🛡️ Precautions</h2>
      <ul>
        $precautionItems
      </ul>
    </div>''' : ''}

    ${shap.isNotEmpty ? '''
    <div class="card">
      <h2>📊 SHAP Explanation</h2>
      <p style="font-size:12px;color:#9AA5C0;margin-bottom:10px;">Symptom impact values from SHAP analysis</p>
      <table>
        $shapRows
      </table>
    </div>''' : ''}

    ${lime.isNotEmpty ? '''
    <div class="card">
      <h2>🧪 LIME Explanation</h2>
      <p style="font-size:12px;color:#9AA5C0;margin-bottom:10px;">Local feature contributions from LIME analysis</p>
      <table>
        $limeRows
      </table>
    </div>''' : ''}

    <div class="disclaimer">
      ⚠️ This is an AI-powered prediction for informational purposes only. It is not a substitute for professional medical advice. Please consult a qualified doctor for proper diagnosis.
    </div>

    <div class="footer">
      Health AI v1.0.0 · Disease Prediction Using XAI
    </div>
  </div>
</body>
</html>
''';

    // Trigger download
    final bytes = utf8.encode(htmlContent);
    final blob = html.Blob([bytes], 'text/html');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement()
      ..href = url
      ..download = 'Health_AI_Report_${disease.replaceAll(' ', '_')}.html'
      ..style.display = 'none';
    html.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
  }
}
