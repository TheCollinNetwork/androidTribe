import 'package:androidtribe/security/redaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('masks an OpenAI-style key, including the masked echo providers send', () {
    final out = redactSecrets(
      'Incorrect API key provided: sk-proj-********abcd1234. See the docs.',
    );
    expect(out, isNot(contains('sk-proj')));
    expect(out, contains('[redacted]'));
  });

  test('masks an Anthropic key', () {
    final out = redactSecrets('invalid x-api-key sk-ant-api03-AAAAAAAAAAAAAAAAAAAA');
    expect(out, isNot(contains('AAAAAAAAAAAA')));
  });

  test('masks a Google key', () {
    final out = redactSecrets('API key AIzaSyA1234567890abcdefghijklmnopqrs is invalid');
    expect(out, isNot(contains('AIzaSyA1234567890')));
  });

  test('masks bearer tokens and key headers', () {
    expect(redactSecrets('Authorization: Bearer abcdef1234567890'),
        isNot(contains('abcdef1234567890')));
    expect(redactSecrets('x-goog-api-key: SOMETHINGSECRET123'),
        isNot(contains('SOMETHINGSECRET123')));
  });

  test('leaves ordinary text alone', () {
    const text = 'The request failed (error 400). The task-force-ready plan.';
    expect(redactSecrets(text), equals(text));
  });

  test('masks a registered secret even if it has no known shape', () {
    SecretRegistry.register('my-weird-key-0000-1111');
    final out = redactSecrets('rejected my-weird-key-0000-1111 today');
    SecretRegistry.clear();
    expect(out, isNot(contains('my-weird-key')));
    expect(out, contains('[redacted]'));
  });

  test('ignores registered secrets that are too short to be safe', () {
    SecretRegistry.register('abc');
    final out = redactSecrets('abc def');
    SecretRegistry.clear();
    expect(out, equals('abc def'));
  });

  test('safeMessage removes "Exception: " and masks secrets', () {
    final out = safeMessage(Exception('boom sk-abcdefghijklmnop'));
    expect(out, isNot(contains('Exception:')));
    expect(out, isNot(contains('abcdefghijklmnop')));
  });

  test('safeMessage caps long messages', () {
    expect(safeMessage('x' * 1000).length < 400, isTrue);
  });
}
