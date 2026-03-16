import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';

void main() {
  runApp(HealthAIApp());
}

class HealthAIApp extends StatelessWidget {
  const HealthAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Health AI",
      theme: ThemeData(
        primaryColor: Color(0xFF2A7FFF),
      ),
      home: WelcomeScreen(),
    );
  }
}
