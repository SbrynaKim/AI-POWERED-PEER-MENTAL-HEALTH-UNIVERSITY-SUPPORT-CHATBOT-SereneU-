import 'package:google_generative_ai/google_generative_ai.dart';

void main() async {
  final apiKey = "AIzaSyBE4bQwocuTvoIZS4l-aLewANDqOv3ITw4";
  final model = GenerativeModel(
    model: 'gemini-flash-latest',
    apiKey: apiKey,
    requestOptions: const RequestOptions(apiVersion: 'v1beta'),
  );

  try {
    print("Testing gemini-flash-latest with v1beta...");
    final response = await model.generateContent([Content.text("Hello")]);
    print("Success! Response: ${response.text}");
  } catch (e) {
    print("Failed: $e");
  }
}
