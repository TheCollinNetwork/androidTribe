/// Keeps secrets out of anything a person (or a log file) could read.
///
/// Plain Dart on purpose: no Flutter imports, so it can be used and tested
/// anywhere.
library;

/// Exact secrets seen at runtime (for example the API key currently in
/// use). Anything registered here is masked wherever it appears, even if
/// it doesn't match a known key format.
class SecretRegistry {
  SecretRegistry._();

  static final Set<String> _secrets = <String>{};

  /// Secrets shorter than this are ignored, so ordinary short words are
  /// never masked by accident.
  static const int minLength = 8;

  static void register(String secret) {
    final trimmed = secret.trim();
    if (trimmed.length >= minLength) _secrets.add(trimmed);
  }

  static void clear() => _secrets.clear();
}

const String _mask = '[redacted]';

// Known key shapes. The look-behind keeps ordinary words that happen to
// contain "sk-" (like "task-force-ready") from being masked.
final RegExp _anthropicKey =
    RegExp(r'(?<![A-Za-z0-9])sk-ant-[A-Za-z0-9_\-*]{6,}');
final RegExp _openAiKey = RegExp(r'(?<![A-Za-z0-9])sk-[A-Za-z0-9_\-*]{8,}');
final RegExp _googleKey = RegExp(r'(?<![A-Za-z0-9])AIza[0-9A-Za-z_\-*]{16,}');
final RegExp _bearerToken =
    RegExp(r'Bearer\s+[A-Za-z0-9._~+/=\-*]{8,}', caseSensitive: false);
final RegExp _secretHeader = RegExp(
  r'''(x-api-key|x-goog-api-key|api[_-]?key|authorization)(["']?\s*[:=]\s*["']?)(?:Bearer\s+)?[^\s"',}]+''',
  caseSensitive: false,
);

/// Masks anything in [text] that looks like (or is) a secret.
String redactSecrets(String text) {
  var out = text;

  for (final secret in SecretRegistry._secrets) {
    out = out.replaceAll(secret, _mask);
  }

  out = out.replaceAllMapped(
    _secretHeader,
    (m) => '${m[1]}${m[2]}$_mask',
  );
  out = out.replaceAll(_bearerToken, 'Bearer $_mask');
  out = out.replaceAll(_anthropicKey, _mask);
  out = out.replaceAll(_openAiKey, _mask);
  out = out.replaceAll(_googleKey, _mask);
  return out;
}

/// Turns any error into text that is safe to show or log: secrets masked,
/// the "Exception: " noise removed, and length capped.
String safeMessage(Object error, {int maxLength = 300}) {
  var text = error.toString().replaceFirst(RegExp(r'^(Exception|Error): '), '');
  text = redactSecrets(text).trim();
  if (text.length > maxLength) text = '${text.substring(0, maxLength)}...';
  return text.isEmpty ? 'Something went wrong.' : text;
}
