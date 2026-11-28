import 'package:flutter/foundation.dart';

import 'redaction.dart';

/// The only way to log. Nothing is printed in release builds, and anything
/// printed in debug builds has secrets masked first.
///
/// `print` and `debugPrint` are not allowed anywhere else (see
/// tool/check_privacy.dart).
class SafeLog {
  SafeLog._();

  static void d(String message) {
    if (!kDebugMode) return;
    debugPrint('[TribeBuilder] ${redactSecrets(message)}');
  }

  static void e(String message, [Object? error]) {
    if (!kDebugMode) return;
    final detail = error == null ? '' : ' (${safeMessage(error)})';
    debugPrint('[TribeBuilder] ${redactSecrets(message)}$detail');
  }
}
