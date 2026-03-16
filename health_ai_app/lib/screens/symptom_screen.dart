import 'package:flutter/material.dart';
import 'loading_screen.dart';

class SymptomScreen extends StatefulWidget {
  const SymptomScreen({super.key});

  @override
  _SymptomScreenState createState() => _SymptomScreenState();
}

class _SymptomScreenState extends State<SymptomScreen> {
  List<String> symptoms = [];
  TextEditingController controller = TextEditingController();

  void addSymptom() {
    if (controller.text.isNotEmpty) {
      setState(() {
        symptoms.add(controller.text);
      });
      controller.clear();
    }
  }

  void analyze() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoadingScreen(symptoms)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Enter Symptoms")),

      body: Padding(
        padding: EdgeInsets.all(20),

        child: Column(
          children: [
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: "Enter symptom",
                suffixIcon: IconButton(
                  icon: Icon(Icons.add),
                  onPressed: addSymptom,
                ),
              ),
            ),

            SizedBox(height: 20),

            Wrap(children: symptoms.map((s) => Chip(label: Text(s))).toList()),

            SizedBox(height: 40),

            ElevatedButton(onPressed: analyze, child: Text("Analyze Symptoms")),
          ],
        ),
      ),
    );
  }
}
