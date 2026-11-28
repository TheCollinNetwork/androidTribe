import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/check_privacy.dart' as rules;

void main() {
  test('the checker still catches what it is supposed to catch', () async {
    expect(await rules.selfTest(), isEmpty);
  });

  test('the project follows the privacy and layering rules', () async {
    final violations = await rules.findViolations(Directory.current);
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
