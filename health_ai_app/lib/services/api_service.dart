import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static Future predict(List symptoms) async {
    var response = await http.post(
      Uri.parse("http://localhost:5000/predict"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"symptoms": symptoms}),
    );

    return jsonDecode(response.body);
  }
}
