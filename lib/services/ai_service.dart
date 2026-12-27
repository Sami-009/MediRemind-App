import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  // Model names to try (Google changes/tiers vary by key). First working one wins.
  static const _models = [
    'gemini-2.0-flash',
    'gemini-2.5-flash',
    'gemini-1.5-flash-latest',
    'gemini-flash-latest',
  ];

  static const _system =
      'You are MediRemind AI Assistant inside a medicine reminder app. '
      'Help users with: understanding their medicine schedule, adherence tips, '
      'how to use the app reminders, general medicine-use information (e.g. take with water/food only when commonly known), '
      'and motivating healthy routines. '
      'Rules: Do NOT diagnose diseases, do NOT prescribe medicines, and do NOT change dosage. '
      'If the user asks for diagnosis, prescription, or emergency help, clearly tell them to contact a doctor/pharmacist or emergency services. '
      'Keep answers short, clear, and practical. Use simple language.';

  Future<String> send({
    required String apiKey,
    required String userMessage,
    required List<Map<String, String>> history,
    String context = '',
  }) async {
    if (apiKey.trim().isEmpty) {
      return 'Gemini API key is missing. Tap the key icon and add your Gemini API key to use the AI Assistant.';
    }

    final contents = <Map<String, dynamic>>[
      {
        'role': 'user',
        'parts': [
          {'text': 'System instructions:\n$_system\n\nApp context:\n$context'}
        ]
      },
      {
        'role': 'model',
        'parts': [
          {'text': 'Understood. I will help with reminders and general medicine guidance, and I will not diagnose or prescribe.'}
        ]
      },
      ...history.map((m) => {
            'role': m['role'] == 'user' ? 'user' : 'model',
            'parts': [
              {'text': m['text'] ?? ''}
            ]
          }),
      {
        'role': 'user',
        'parts': [
          {'text': userMessage}
        ]
      },
    ];

    final payload = jsonEncode({
      'contents': contents,
      'generationConfig': {
        'temperature': 0.4,
        'maxOutputTokens': 500,
      }
    });

    Exception? lastErr;
    for (final model in _models) {
      final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${apiKey.trim()}');
      try {
        final res = await http
            .post(uri, headers: {'Content-Type': 'application/json'}, body: payload)
            .timeout(const Duration(seconds: 30));

        if (res.statusCode == 200) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final candidates = body['candidates'] as List?;
          if (candidates == null || candidates.isEmpty) {
            return 'I could not generate a response. Please try again.';
          }
          final content = candidates.first['content'] as Map<String, dynamic>?;
          final parts = content?['parts'] as List?;
          final text = parts
                  ?.map((p) => (p as Map<String, dynamic>)['text']?.toString() ?? '')
                  .join('\n')
                  .trim() ??
              '';
          return text.isEmpty ? 'I could not generate a response. Please try again.' : text;
        }

        String msg = 'AI request failed (${res.statusCode}).';
        bool modelNotFound = false;
        try {
          final body = jsonDecode(res.body);
          final err = body['error']?['message'];
          if (err is String && err.isNotEmpty) msg = err;
          final status = body['error']?['status']?.toString() ?? '';
          final lower = msg.toLowerCase();
          modelNotFound = res.statusCode == 404 ||
              status == 'NOT_FOUND' ||
              lower.contains('not found') ||
              lower.contains('not supported');
        } catch (_) {
          modelNotFound = res.statusCode == 404;
        }

        if (res.statusCode == 400 || res.statusCode == 401 || res.statusCode == 403) {
          // Key/permission issue - don't hide behind fallback.
          throw Exception('$msg\n\nCheck that your Gemini API key is valid and has access to Gemini API.');
        }

        lastErr = Exception(msg);
        if (!modelNotFound) {
          // Other error (quota, server etc.) - no point trying different model names.
          throw lastErr;
        }
        // else try next model
      } catch (e) {
        if (e is Exception && e.toString().contains('Check that your Gemini API key')) rethrow;
        if (e is Exception && lastErr != null && !e.toString().contains('not found') && !e.toString().contains('NOT_FOUND')) {
          // non-model error already thrown above; this is just in case
        }
        if (e is Exception && (e.toString().toLowerCase().contains('not found') || e.toString().toLowerCase().contains('not supported'))) {
          lastErr = e;
          continue;
        }
        // For network/timeout or other errors, surface them.
        if (e.toString().contains('TimeoutException') || e.toString().contains('SocketException') || e.toString().contains('ClientException')) {
          rethrow;
        }
        lastErr = e is Exception ? e : Exception(e.toString());
        // If it was a model-not-found we continued; otherwise rethrow
        final s = e.toString().toLowerCase();
        if (!(s.contains('not found') || s.contains('not supported'))) rethrow;
      }
    }
    throw lastErr ?? Exception('No compatible Gemini model found for this API key.');
  }
}
