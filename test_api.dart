import 'package:google_generative_ai/google_generative_ai.dart';

void main() async {
  final apiKey = "AIzaSyBE4bQwocuTvoIZS4l-aLewANDqOv3ITw4";
  final model = GenerativeModel(
    model: 'gemini-1.5-flash',
    apiKey: apiKey,
    requestOptions: const RequestOptions(apiVersion: 'v1'),
  );

  try {
    print("Testing gemini-1.5-flash with v1...");
    final response = await model.generateContent([Content.text("Hello")]);
    print("Success! Response: ${response.text}");
  } catch (e) {
    print("Failed with v1: $e");
    
    try {
      print("Testing gemini-1.5-flash with v1beta...");
      final modelBeta = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        requestOptions: const RequestOptions(apiVersion: 'v1beta'),
      );
      final responseBeta = await modelBeta.generateContent([Content.text("Hello")]);
      print("Success with v1beta! Response: ${responseBeta.text}");
    } catch (e2) {
      print("Failed with v1beta: $e2");
    }
  }
}
