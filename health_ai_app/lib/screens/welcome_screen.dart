import 'package:flutter/material.dart';
import 'symptom_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2A7FFF), Color(0xFF00BFA6)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.health_and_safety, size: 120, color: Colors.white),

              SizedBox(height: 20),

              Text(
                "Welcome to Health AI",
                style: TextStyle(
                  fontSize: 28,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),

              SizedBox(height: 10),

              Text(
                "Your AI Health Assistant",
                style: TextStyle(color: Colors.white70),
              ),

              SizedBox(height: 40),

              ElevatedButton(
                child: Text("LET'S CHECK OUR HEALTH"),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => SymptomScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
