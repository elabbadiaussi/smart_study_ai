import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class AIService {
  // La clé vient du fichier .env (plus jamais en dur dans le code)
  static String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  static const String _modelName = 'gemini-2.5-flash';

  static const String _systemPrompt =
      'Tu es Smart Study AI, un assistant intelligent pour aider les étudiants dans leurs études. '
      'Tu réponds en français de manière claire, pédagogique et bienveillante. '
      'Tu structures tes réponses avec des points, des listes ou des étapes quand c\'est utile. '
      'Si on te pose une question hors-sujet (pas liée aux études), tu réponds gentiment mais tu rediriges vers l\'étude. '
      'Si tu ne sais pas, tu le dis honnêtement.';

  // ====== MODÈLE SDK (utilisé uniquement pour le CHAT) ======
  static GenerativeModel? _modelInstance;
  static GenerativeModel get _model {
    _modelInstance ??= GenerativeModel(
      model: _modelName,
      apiKey: _apiKey,
      systemInstruction: Content.system(_systemPrompt),
    );
    return _modelInstance!;
  }

  // ============================================================
  //  RÉSUMÉ — VERSION API REST (appel HTTP fait à la main)
  // ============================================================
  static Future<String> summarizeNote({
    required String title,
    required String content,
  }) async {
    final prompt = '''
Résume la note ci-dessous en français de manière claire et structurée.

Règles :
- Utilise 3 à 5 points clés maximum
- Sois concis mais garde l'essentiel
- Mets en valeur les concepts importants

Titre : $title

Contenu :
$content

Retourne UNIQUEMENT le résumé.
''';

    // Endpoint REST officiel de l'API Gemini
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_modelName:generateContent?key=$_apiKey',
    );

    final body = jsonEncode({
      'system_instruction': {
        'parts': [
          {'text': _systemPrompt}
        ]
      },
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
    });

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text']
            as String?;
        return text ?? 'Aucun résumé généré.';
      } else {
        throw Exception(_friendlyError(
            'statusCode ${response.statusCode} : ${response.body}'));
      }
    } catch (e) {
      throw Exception(_friendlyError(e.toString()));
    }
  }

  // ============================================================
  //  CHAT — reste sur le SDK
  // ============================================================
  static ChatSession startChat({List<Content>? history}) {
    return _model.startChat(history: history ?? []);
  }

  static Future<String> sendMessage({
    required ChatSession session,
    required String message,
  }) async {
    try {
      final response = await session.sendMessage(Content.text(message));
      return response.text ?? 'Désolé, je n\'ai pas pu répondre.';
    } catch (e) {
      throw Exception(_friendlyError(e.toString()));
    }
  }

  static String _friendlyError(String e) {
    if (e.contains('API key') || e.contains('API_KEY') || e.contains('400')) {
      return 'Clé API invalide.';
    }
    if (e.contains('quota') || e.contains('429')) {
      return 'Trop de requêtes. Attends 1 minute.';
    }
    if (e.contains('SocketException') || e.contains('network')) {
      return 'Pas de connexion internet.';
    }
    return 'Erreur : $e';
  }
}