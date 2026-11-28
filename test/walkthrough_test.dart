import 'package:androidtribe/models/llm_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every AI provider has a guide that ends by telling you to paste the key', () {
    for (final provider in LlmProvider.values) {
      final steps = provider.walkthrough;
      expect(steps.length >= 4, isTrue, reason: provider.displayName);
      for (final step in steps) {
        expect(step.title.trim().isNotEmpty, isTrue, reason: provider.displayName);
        expect(step.body.trim().isNotEmpty, isTrue, reason: '${provider.displayName}: ${step.title}');
      }
      expect(steps.last.title.startsWith('Paste'), isTrue, reason: provider.displayName);
    }
  });

  test('every provider guide starts from a secure address and has models to try', () {
    for (final provider in LlmProvider.values) {
      expect(provider.consoleUrl.startsWith('https://'), isTrue, reason: provider.displayName);
      expect(provider.fallbackModels.isNotEmpty, isTrue, reason: provider.displayName);
    }
  });
}
