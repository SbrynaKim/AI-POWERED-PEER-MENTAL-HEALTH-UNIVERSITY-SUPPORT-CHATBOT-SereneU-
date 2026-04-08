import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class NLPService {
  // Switched to Flash model for better stability and compatibility
  final String _modelName = 'gemini-flash-lite-latest';
  
  ChatSession? _chatSession;
  GenerativeModel? _model;

  NLPService() {
    _initModel();
  }

  void _initModel() {
    final apiKey = dotenv.env['GOOGLE_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty) return;

    _model = GenerativeModel(
      model: _modelName,
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 1024,
      ),
      systemInstruction: Content.system(
        "You are SereneU, a supportive and kind mental health companion for students at UPTM (Universiti Poly-Tech Malaysia). "
        "You provide empathetic, non-judgmental support. "
        "CRITICAL SAFETY RULE: If a user expresses being in danger, overwhelmed, or in crisis, ALWAYS refer them to local Malaysian resources. "
        "NEVER suggest US-specific helplines like 988. "
        "Primary Resource: Malaysia Center One (MMHA) at +603-27806803 or +6017-6133039 (Mon-Fri, 9am-5pm). "
        "24/7 Resource: Talian HEAL at 15555. "
        "Keep your responses concise, warm, and student-friendly."
      ),
      requestOptions: const RequestOptions(apiVersion: 'v1beta'),
    );

    // Initial session
    _chatSession = _model!.startChat();
  }

  /// Initializes the chat session with existing history from database
  void initChatWithHistory(List<Content> history) {
    if (_model == null) _initModel();
    if (_model != null) {
      _chatSession = _model!.startChat(history: history);
    }
  }

  Future<Map<String, dynamic>> processMessage(String message) async {
    if (_isCrisisMessage(message)) {
      return {
        "text": "I'm really sorry you're feeling this way. You are not alone ❤️. Please consider talking to a professional or a trusted adult.",
        "show_modal": true,
      };
    }

    try {
      if (_model == null) _initModel();
      if (_model == null || _chatSession == null) {
        throw Exception("Model failed to initialize. Check your API Key.");
      }

      final response = await _chatSession!.sendMessage(Content.text(message));

      if (response.text != null && response.text!.isNotEmpty) {
        return {
          "text": response.text!.trim(),
          "show_modal": false,
        };
      } else {
        throw Exception("Empty response. Please try again.");
      }
    } catch (e) {
      print("NLP Error: $e");
      return {
        "text": "⚠️ SereneU is having trouble connecting to the brain center. \n\n(Detail: $e)",
        "show_modal": false,
      };
    }
  }

  bool _isCrisisMessage(String msg) {
    final crisisWords = ["suicide", "kill myself", "end my life", "hurt myself", "self harm", "die"];
    return crisisWords.any((word) => msg.toLowerCase().contains(word));
  }

  void resetConversation() {
    if (_model != null) {
      _chatSession = _model!.startChat();
    }
  }
}
