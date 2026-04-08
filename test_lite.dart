import 'package:google_generative_ai/google_generative_ai.dart';

void main() async {
  final apiKey = "AIzaSyBE4bQwocuTvoIZS4l-aLewANDqOv3ITw4";
  final model = GenerativeModel(
    model: 'gemini-2.0-flash-lite',
    apiKey: apiKey,
    requestOptions: const RequestOptions(apiVersion: 'v1'),
  );

  try {
    print("Testing gemini-2.0-flash-lite with v1...");
    final response = await model.generateContent([Content.text("Hello")]);
    print("Success! Response: ${response.text}");
  } catch (e) {
    print("Failed: $e");
  }
}
