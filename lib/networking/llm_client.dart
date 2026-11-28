import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/llm_provider.dart';
import '../models/llm_types.dart';
import '../security/redaction.dart';

/// Sends one prompt to Claude, ChatGPT or Gemini using the caller's own
/// API key, and returns the reply text.
///
/// This is the ONLY place the app talks to the network. Rules it keeps:
///  * HTTPS only.
///  * The key goes in a header, never in a URL.
///  * The key is never logged, and any error text from the provider is
///    scrubbed of secrets before it can reach the screen.
class LlmClient {
  final http.Client _http;

  LlmClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  void close() => _http.close();

  Future<String> complete({
    required LlmProvider provider,
    required String apiKey,
    required String model,
    required String system,
    required String prompt,
    int maxTokens = 1024,
  }) {
    // From here on, this exact key is masked wherever it might appear.
    SecretRegistry.register(apiKey);

    return switch (provider) {
      LlmProvider.claude => _claude(apiKey, model, system, prompt, maxTokens),
      LlmProvider.openai => _openai(apiKey, model, system, prompt),
      LlmProvider.gemini => _gemini(apiKey, model, system, prompt),
    };
  }

  /// Like [complete], but tries each model in [models] until one is
  /// accepted. Only "model not found" moves on to the next model; a bad
  /// key, no credit, or a network problem stops straight away.
  Future<LlmReply> completeWithFallback({
    required LlmProvider provider,
    required String apiKey,
    required List<String> models,
    required String system,
    required String prompt,
    int maxTokens = 1024,
  }) async {
    LlmException? notFound;
    for (final model in models) {
      try {
        final text = await complete(
          provider: provider,
          apiKey: apiKey,
          model: model,
          system: system,
          prompt: prompt,
          maxTokens: maxTokens,
        );
        return LlmReply(text, model);
      } on ModelNotFoundException catch (e) {
        notFound = e;
      }
    }
    throw notFound ?? const LlmException('No AI model is available to try.');
  }

  // ---- Claude (Anthropic Messages API) -----------------------------------

  Future<String> _claude(
    String apiKey,
    String model,
    String system,
    String prompt,
    int maxTokens,
  ) async {
    final json = await _post(
      LlmProvider.claude,
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
        'content-type': 'application/json',
      },
      body: {
        'model': model,
        'max_tokens': maxTokens,
        'system': system,
        'messages': [
          {'role': 'user', 'content': prompt},
        ],
      },
    );

    final content = json['content'];
    if (content is List) {
      final text = content
          .whereType<Map>()
          .where((block) => block['type'] == 'text')
          .map((block) => block['text'])
          .whereType<String>()
          .join();
      if (text.trim().isNotEmpty) return text.trim();
    }
    throw const LlmException('Claude sent back an empty reply. Try again.');
  }

  // ---- ChatGPT (OpenAI Chat Completions) ---------------------------------

  Future<String> _openai(
    String apiKey,
    String model,
    String system,
    String prompt,
  ) async {
    final json = await _post(
      LlmProvider.openai,
      Uri.parse('https://api.openai.com/v1/chat/completions'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'content-type': 'application/json',
      },
      // No max-token or temperature settings on purpose: newer models
      // reject some of them, and the defaults are fine for short posts.
      body: {
        'model': model,
        'messages': [
          {'role': 'system', 'content': system},
          {'role': 'user', 'content': prompt},
        ],
      },
    );

    final choices = json['choices'];
    if (choices is List && choices.isNotEmpty && choices.first is Map) {
      final message = (choices.first as Map)['message'];
      final text = message is Map ? message['content'] : null;
      if (text is String && text.trim().isNotEmpty) return text.trim();
    }
    throw const LlmException('ChatGPT sent back an empty reply. Try again.');
  }

  // ---- Gemini (Google generateContent) -----------------------------------

  Future<String> _gemini(
    String apiKey,
    String model,
    String system,
    String prompt,
  ) async {
    final json = await _post(
      LlmProvider.gemini,
      Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      ),
      // The key goes in a header, never in the URL, so it can't end up in
      // a logged address or an error message.
      headers: {
        'x-goog-api-key': apiKey,
        'content-type': 'application/json',
      },
      // No output-token cap: Gemini's "thinking" tokens count toward it and
      // a small cap can leave the visible reply empty.
      body: {
        'systemInstruction': {
          'parts': [
            {'text': system},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': prompt},
            ],
          },
        ],
      },
    );

    final candidates = json['candidates'];
    if (candidates is List && candidates.isNotEmpty && candidates.first is Map) {
      final content = (candidates.first as Map)['content'];
      final parts = content is Map ? content['parts'] : null;
      if (parts is List) {
        final text = parts
            .whereType<Map>()
            .map((part) => part['text'])
            .whereType<String>()
            .join();
        if (text.trim().isNotEmpty) return text.trim();
      }
    }
    throw const LlmException('Gemini sent back an empty reply. Try again.');
  }

  // ---- shared plumbing ---------------------------------------------------

  Future<Map<String, dynamic>> _post(
    LlmProvider provider,
    Uri uri, {
    required Map<String, String> headers,
    required Map<String, dynamic> body,
  }) async {
    if (uri.scheme != 'https') {
      throw const LlmException(
        'Refusing to send data over an insecure connection.',
      );
    }

    final http.Response response;
    try {
      response = await _http
          .post(uri, headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw const LlmException(
        'The request timed out. Check your connection and try again.',
      );
    } catch (_) {
      // The underlying error text can include the address, so it is not
      // passed along.
      throw LlmException(
        'Could not reach ${provider.company}. Check your internet connection.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        // fall through to the error below
      }
      throw LlmException('${provider.company} sent back something unexpected.');
    }

    // Providers sometimes echo part of a bad key in their error text
    // (OpenAI does), so every message is scrubbed before it leaves here.
    final message = redactSecrets(
      _describeError(provider, response.statusCode, response.body),
    );
    if (response.statusCode == 404) throw ModelNotFoundException(message);
    throw LlmException(message);
  }

  String _describeError(LlmProvider provider, int status, String body) {
    switch (status) {
      case 401:
      case 403:
        return 'The provider rejected your API key. Check that it is correct and still active.';
      case 404:
        return 'That model was not found. Check the model name under Advanced on the key screen.';
      case 429:
        return 'Rate limit or credit limit reached. Check your usage and billing with ${provider.company}.';
    }
    if (status >= 500) {
      return '${provider.company} is having trouble right now. Try again in a minute.';
    }
    final detail = _extractMessage(body);
    return detail == null
        ? 'The request failed (error $status).'
        : 'The request failed: $detail';
  }

  String? _extractMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is Map) {
        final message = (decoded['error'] as Map)['message'];
        if (message is String && message.trim().isNotEmpty) {
          final text = message.trim();
          return text.length > 200 ? '${text.substring(0, 200)}...' : text;
        }
      }
    } catch (_) {
      // not JSON - nothing useful to show
    }
    return null;
  }
}
