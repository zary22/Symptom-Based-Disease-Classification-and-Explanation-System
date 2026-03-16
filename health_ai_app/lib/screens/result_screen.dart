import 'package:flutter/material.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;

  const ResultScreen(this.result, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Prediction Result")),

      body: Padding(
        padding: EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Predicted Disease", style: TextStyle(fontSize: 18)),

            Text(
              result["predicted_disease"],
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),

            SizedBox(height: 20),

            Text("Medical Advice"),

            ...result["medical_advice"]["precautions"]
                .map<Widget>((p) => Text("• $p"))
                .toList(),
          ],
        ),
      ),
    );
  }
}
