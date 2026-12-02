import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../app_state.dart';

class AiService {
  static const Duration _timeout = Duration(seconds: 60);
  
  String? _apiKey;
  String? _apiProvider;

  AiService() {
    // Try to get API key from AppState first, then fall back to .env
    _apiKey = AppState.instance.aiApiKey ?? dotenv.env['AI_API_KEY'];
    _apiProvider = AppState.instance.aiApiProvider ?? dotenv.env['AI_API_PROVIDER'] ?? 'openai';
  }

  /// Set API key programmatically (for user settings)
  void setApiKey(String apiKey) {
    _apiKey = apiKey;
  }

  /// Set API provider programmatically
  void setApiProvider(String provider) {
    _apiProvider = provider;
  }

  /// Generates a structured summary from text using LLM API
  Future<Map<String, dynamic>> generateSummary(String text, String subjectName) async {
    if (_apiKey == null || _apiKey!.isEmpty || _apiKey == 'your_api_key_here') {
      throw Exception('API key not configured. Please set your API key in settings.');
    }

    // Truncate text if too long (to avoid token limits)
    final truncatedText = text.length > 10000 ? text.substring(0, 10000) : text;

    final prompt = '''Analyze the following lecture notes for the subject "$subjectName" and provide a structured summary in JSON format with the following structure:
{
  "coreConcepts": ["concept1", "concept2", ...],
  "keyTerminology": [{"term": "term1", "definition": "definition1"}, {"term": "term2", "definition": "definition2"}, ...],
  "examHints": ["hint1", "hint2", ...]
}

Requirements:
- coreConcepts: List 5-8 main concepts or topics covered
- keyTerminology: List 8-12 important terms with clear, concise definitions
- examHints: List 5-8 practical study tips and likely exam topics

Lecture notes:
$truncatedText

Respond ONLY with valid JSON in the exact format specified above.''';

    try {
      switch (_apiProvider?.toLowerCase()) {
        case 'openai':
          return await _callOpenAI(prompt);
        case 'gemini':
          return await _callGemini(prompt);
        case 'claude':
          return await _callClaude(prompt);
        default:
          throw Exception('Unsupported API provider: $_apiProvider');
      }
    } catch (e) {
      if (e.toString().contains('API key')) {
        rethrow;
      }
      throw Exception('Failed to generate summary: $e');
    }
  }

  Future<Map<String, dynamic>> _callOpenAI(String prompt) async {
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');
    
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4',
          'messages': [
            {'role': 'system', 'content': 'You are a helpful assistant that creates structured summaries of lecture notes. Always respond with valid JSON.'},
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.3,
          'max_tokens': 2000,
        }),
      ).timeout(_timeout);

      if (response.statusCode == 401) {
        throw Exception('API key invalid. Please check your OpenAI API key in settings.');
      }

      if (response.statusCode != 200) {
        throw Exception('API request failed with status ${response.statusCode}: ${response.body}');
      }

      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'] as String;
      
      // Try to parse the JSON response
      return _parseJsonResponse(content);
    } catch (e) {
      if (e.toString().contains('timeout')) {
        throw Exception('Network error: Request timed out. Please check your internet connection.');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _callGemini(String prompt) async {
    final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=$_apiKey');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.3,
            'maxOutputTokens': 2000,
          }
        }),
      ).timeout(_timeout);

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('API key invalid. Please check your Gemini API key in settings.');
      }

      if (response.statusCode != 200) {
        throw Exception('API request failed with status ${response.statusCode}: ${response.body}');
      }

      final data = jsonDecode(response.body);
      final content = data['candidates'][0]['content']['parts'][0]['text'] as String;
      
      return _parseJsonResponse(content);
    } catch (e) {
      if (e.toString().contains('timeout')) {
        throw Exception('Network error: Request timed out. Please check your internet connection.');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _callClaude(String prompt) async {
    final url = Uri.parse('https://api.anthropic.com/v1/messages');
    
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': _apiKey!,
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': 'claude-3-sonnet-20240229',
          'max_tokens': 2000,
          'messages': [
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.3,
        }),
      ).timeout(_timeout);

      if (response.statusCode == 401) {
        throw Exception('API key invalid. Please check your Claude API key in settings.');
      }

      if (response.statusCode != 200) {
        throw Exception('API request failed with status ${response.statusCode}: ${response.body}');
      }

      final data = jsonDecode(response.body);
      final content = data['content'][0]['text'] as String;
      
      return _parseJsonResponse(content);
    } catch (e) {
      if (e.toString().contains('timeout')) {
        throw Exception('Network error: Request timed out. Please check your internet connection.');
      }
      rethrow;
    }
  }

  Map<String, dynamic> _parseJsonResponse(String content) {
    // Remove markdown code blocks if present
    String cleanedContent = content.trim();
    if (cleanedContent.startsWith('```json')) {
      cleanedContent = cleanedContent.substring(7);
    } else if (cleanedContent.startsWith('```')) {
      cleanedContent = cleanedContent.substring(3);
    }
    if (cleanedContent.endsWith('```')) {
      cleanedContent = cleanedContent.substring(0, cleanedContent.length - 3);
    }
    cleanedContent = cleanedContent.trim();

    try {
      final parsed = jsonDecode(cleanedContent) as Map<String, dynamic>;
      
      // Validate structure
      if (!parsed.containsKey('coreConcepts') || 
          !parsed.containsKey('keyTerminology') || 
          !parsed.containsKey('examHints')) {
        throw Exception('Invalid response structure from AI');
      }
      
      return parsed;
    } catch (e) {
      throw Exception('Failed to parse AI response as JSON: $e');
    }
  }
}
