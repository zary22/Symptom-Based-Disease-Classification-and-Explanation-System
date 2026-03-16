import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'result_screen.dart';

class LoadingScreen extends StatefulWidget {
  final List<dynamic> symptoms;

  const LoadingScreen(this.symptoms, {super.key});

  @override
  _LoadingScreenState createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  @override
  void initState() {
    super.initState();
    predict();
  }

  void predict() async {
    try {
      var result = await ApiService.predict(widget.symptoms);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => ResultScreen(result)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: Unable to analyze symptoms. Please check your connection and try again.",
            ),
          ),
        );
        // Optionally, go back to symptom screen
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),

            SizedBox(height: 20),

            Text("AI analyzing your symptoms..."),
          ],
        ),
      ),
    );
  }
}
