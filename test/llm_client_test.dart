import 'dart:convert';

import 'package:androidtribe/models/llm_provider.dart';
import 'package:androidtribe/models/llm_types.dart';
import 'package:androidtribe/networking/llm_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _key = 'test-key-AAAA1111BBBB2222';

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

Future<Object?> _thrown(Future<Object?> Function() action) async {
  try {
    await action();
  } catch (e) {
    return e;
  }
  return null;
}

Future<String> _ask(LlmClient client, LlmProvider provider) => client.complete(
      provider: provider,
      apiKey: _key,
      model: 'm',
      system: 's',
      prompt: 'p',
    );

void main() {
  test('Claude: key travels in a header, never in the URL or body', () async {
    late http.Request seen;
    final client = LlmClient(
      httpClient: MockClient((request) async {
        seen = request;
        return _json({
          'content': [
            {'type': 'text', 'text': 'Hello'},
          ],
        });
      }),
    );

    expect(await _ask(client, LlmProvider.claude), equals('Hello'));
    expect(seen.url.scheme, equals('https'));
    expect(seen.headers['x-api-key'], equals(_key));
    expect(seen.url.toString(), isNot(contains(_key)));
    expect(seen.body, isNot(contains(_key)));
  });

  test('ChatGPT: key travels in a header, never in the URL or body', () async {
    late http.Request seen;
    final client = LlmClient(
      httpClient: MockClient((request) async {
        seen = request;
        return _json({
          'choices': [
            {
              'message': {'content': 'Hi there'},
            },
          ],
        });
      }),
    );

    expect(await _ask(client, LlmProvider.openai), equals('Hi there'));
    expect(seen.url.scheme, equals('https'));
    expect(seen.headers['Authorization'], equals('Bearer $_key'));
    expect(seen.url.toString(), isNot(contains(_key)));
    expect(seen.body, isNot(contains(_key)));
  });

  test('Gemini: key travels in a header, never in the URL or body', () async {
    late http.Request seen;
    final client = LlmClient(
      httpClient: MockClient((request) async {
        seen = request;
        return _json({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Yo'},
                ],
              },
            },
          ],
        });
      }),
    );

    expect(await _ask(client, LlmProvider.gemini), equals('Yo'));
    expect(seen.url.scheme, equals('https'));
    expect(seen.headers['x-goog-api-key'], equals(_key));
    expect(seen.url.toString(), isNot(contains(_key)));
    expect(seen.body, isNot(contains(_key)));
  });

  test('a rejected key gives a friendly message, not the raw response', () async {
    final client = LlmClient(
      httpClient: MockClient((_) async => _json({
            'error': {'message': 'raw provider text'},
          }, 401)),
    );
    final error = await _thrown(() => _ask(client, LlmProvider.openai));
    expect(error is LlmException, isTrue);
    expect((error as LlmException).message, contains('rejected your API key'));
    expect(error.message, isNot(contains('raw provider text')));
  });

  test('a provider that echoes the key in an error never reaches the screen', () async {
    final client = LlmClient(
      httpClient: MockClient((_) async => _json({
            'error': {'message': 'Bad request for $_key please fix'},
          }, 400)),
    );
    final error = await _thrown(() => _ask(client, LlmProvider.claude));
    expect(error is LlmException, isTrue);
    expect((error as LlmException).message, isNot(contains(_key)));
    expect(error.message, contains('[redacted]'));
  });

  test('network failures never expose the address that was called', () async {
    final client = LlmClient(
      httpClient: MockClient((_) async {
        throw Exception('SocketException: Failed host lookup: api.openai.com');
      }),
    );
    final error = await _thrown(() => _ask(client, LlmProvider.openai));
    expect(error is LlmException, isTrue);
    expect((error as LlmException).message, isNot(contains('lookup')));
    expect(error.message, isNot(contains('api.openai.com')));
  });

  test('"model not found" moves on to the next model', () async {
    var calls = 0;
    final client = LlmClient(
      httpClient: MockClient((request) async {
        calls++;
        if (request.body.contains('"model":"bad"')) {
          return _json({'error': {'message': 'no such model'}}, 404);
        }
        return _json({
          'choices': [
            {
              'message': {'content': 'worked'},
            },
          ],
        });
      }),
    );

    final reply = await client.completeWithFallback(
      provider: LlmProvider.openai,
      apiKey: _key,
      models: ['bad', 'good'],
      system: 's',
      prompt: 'p',
    );
    expect(reply.text, equals('worked'));
    expect(reply.model, equals('good'));
    expect(calls, equals(2));
  });

  test('a bad key stops immediately instead of trying every model', () async {
    var calls = 0;
    final client = LlmClient(
      httpClient: MockClient((_) async {
        calls++;
        return _json({'error': {'message': 'nope'}}, 401);
      }),
    );

    final error = await _thrown(() => client.completeWithFallback(
          provider: LlmProvider.openai,
          apiKey: _key,
          models: ['a', 'b', 'c'],
          system: 's',
          prompt: 'p',
        ));
    expect(error is LlmException, isTrue);
    expect(calls, equals(1));
  });
}
