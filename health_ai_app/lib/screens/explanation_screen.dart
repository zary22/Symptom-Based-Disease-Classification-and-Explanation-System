import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class ExplanationScreen extends StatelessWidget {
  final Map<String, dynamic> result;

  const ExplanationScreen(this.result, {super.key});

  @override
  Widget build(BuildContext context) {
    final shap = result["shap_explanation"] as Map<String, dynamic>?;

    if (shap == null) {
      return Scaffold(
        appBar: AppBar(title: Text("AI Explanation")),
        body: Center(child: Text("No explanation data available")),
      );
    }

    final barGroups = shap.entries.map((entry) {
      final value = entry.value;
      final double yValue;
      if (value is num) {
        yValue = value.toDouble();
      } else {
        yValue = 0.0; // or handle error
      }
      return BarChartGroupData(
        x: shap.keys.toList().indexOf(entry.key),
        barRods: [BarChartRodData(toY: yValue)],
      );
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text("AI Explanation")),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: BarChart(BarChartData(barGroups: barGroups)),
      ),
    );
  }
}
