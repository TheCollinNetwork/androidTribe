// Privacy and layering guardrails for TribeBuilder (Android).
//
// Run from the project root:
//     dart run tool/check_privacy.dart
//     dart run tool/check_privacy.dart --self-test   (checks the checker)
//
// It also runs as part of `flutter test` (test/privacy_rules_test.dart).
// Exit code 1 means a rule was broken. The rules are explained in
// docs/PRIVACY_AND_SECURITY.md.
import 'dart:io';

class Violation {
  final String file;
  final int line;
  final String rule;
  final String message;

  const Violation(this.file, this.line, this.rule, this.message);

  @override
  String toString() =>
      line > 0 ? '$file:$line  [$rule] $message' : '$file  [$rule] $message';
}

const _storagePluginHome = {
  'package:flutter_secure_storage/': 'lib/security/secure_storage.dart',
  'package:shared_preferences/': 'lib/security/legacy_migration.dart',
};

const _uiForbiddenImports = [
  'networking/',
  'package:http/',
  'package:flutter_secure_storage/',
  'package:shared_preferences/',
  'security/secure_storage.dart',
  'security/legacy_migration.dart',
];

final _importLine = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');
final _printCall = RegExp(r'(^|[^A-Za-z0-9_.])(print|debugPrint)\s*\(');
final _secretLiterals = <RegExp>[
  RegExp(r'(?<![A-Za-z0-9])sk-[A-Za-z0-9_\-]{20,}'),
  RegExp(r'(?<![A-Za-z0-9])AIza[0-9A-Za-z_\-]{30,}'),
  RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'),
  RegExp(r'(?<![A-Za-z0-9])ghp_[A-Za-z0-9]{30,}'),
  RegExp(r'(?<![A-Za-z0-9])xox[baprs]-[A-Za-z0-9-]{10,}'),
  RegExp(r'AKIA[0-9A-Z]{16}'),
];
final _secretInterpolation = RegExp(
  r'\$\{?[\w.]*(apiKey|secret|token|password|passphrase|privateKey|accessToken|refreshToken)\b',
);
final _rawErrorInterpolation = RegExp(r'\$e\b|\$\{e\}');
final _clipboardSecret = RegExp(
  r'Clipboard\.setData\([^;]*(apiKey|token|secret|password|_keyController)',
  caseSensitive: false,
);

const _gitignoreRequired = <String, List<String>>{
  '.env': ['.env', '.env*', '*.env'],
  '*.jks': ['*.jks'],
  '*.keystore': ['*.keystore'],
  '*.p12': ['*.p12'],
  '*.pem': ['*.pem'],
  'key.properties': ['key.properties'],
  'local.properties': ['local.properties'],
  'secrets.json': ['secrets.json'],
};

final _trackedSecretFiles = <RegExp>[
  RegExp(r'\.(jks|keystore|p12|pem)$'),
  RegExp(r'(^|/)key\.properties$'),
  RegExp(r'(^|/)\.env(\..*)?$'),
  RegExp(r'(^|/)local\.properties$'),
  RegExp(r'(^|/)secrets?\.json$'),
];

String _norm(String path) => path.replaceAll('\\', '/');

String _relative(String root, String path) {
  final r = _norm(root).replaceAll(RegExp(r'/+$'), '');
  final p = _norm(path);
  return p.startsWith('$r/') ? p.substring(r.length + 1) : p;
}

bool _isCommentLine(String line) => line.trimLeft().startsWith('//');

/// Checks the whole project under [root]. Returns every broken rule.
Future<List<Violation>> findViolations(Directory root) async {
  final violations = <Violation>[];
  final rootPath = root.absolute.path;

  // ---- Dart source rules (lib/) -------------------------------------------
  final libDir = Directory('$rootPath/lib');
  if (libDir.existsSync()) {
    final files = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    for (final file in files) {
      final rel = _relative(rootPath, file.path);
      final text = file.readAsStringSync();
      final lines = text.split('\n');
      final isUi =
          rel.startsWith('lib/screens/') || rel.startsWith('lib/widgets/');
      final isLogic =
          rel.startsWith('lib/services/') ||
          rel.startsWith('lib/networking/') ||
          rel.startsWith('lib/security/') ||
          rel.startsWith('lib/repositories/') ||
          rel.startsWith('lib/models/');
      final inNetworking = rel.startsWith('lib/networking/');

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final n = i + 1;

        // S2: secrets must never be written into source, even in comments.
        for (final pattern in _secretLiterals) {
          if (pattern.hasMatch(line)) {
            violations.add(
              Violation(rel, n, 'S2', 'Looks like a hard-coded secret or key.'),
            );
            break;
          }
        }

        final m = _importLine.firstMatch(line);
        if (m != null) {
          final target = m.group(1)!;

          // P1: storage plugins live in exactly one file each.
          _storagePluginHome.forEach((plugin, home) {
            if (target.startsWith(plugin) && rel != home) {
              violations.add(
                Violation(
                  rel,
                  n,
                  'P1',
                  'Only $home may import $plugin. Use SecretStorage instead.',
                ),
              );
            }
          });

          // P2: only the networking layer may use the HTTP package.
          if (target.startsWith('package:http/') && !inNetworking) {
            violations.add(
              Violation(
                rel,
                n,
                'P2',
                'Only lib/networking/ may import the HTTP package.',
              ),
            );
          }

          // L1: UI never reaches into storage or network.
          if (isUi) {
            for (final banned in _uiForbiddenImports) {
              if (target.contains(banned)) {
                violations.add(
                  Violation(
                    rel,
                    n,
                    'L1',
                    'Screens and widgets must not import "$banned". Go through a service.',
                  ),
                );
                break;
              }
            }
          }

          // L2: logic layers never depend on UI.
          if (isLogic && RegExp(r'(^|/)(screens|widgets)/').hasMatch(target)) {
            violations.add(
              Violation(
                rel,
                n,
                'L2',
                'Services, networking, security, repositories and models must not import UI code.',
              ),
            );
          }

          // S1 (dart:developer logging)
          if (target == 'dart:developer' &&
              rel != 'lib/security/safe_log.dart') {
            violations.add(
              Violation(rel, n, 'S1', 'Use SafeLog instead of dart:developer.'),
            );
          }
          continue;
        }

        if (_isCommentLine(line)) continue;

        // S1: all logging goes through SafeLog.
        if (rel != 'lib/security/safe_log.dart' && _printCall.hasMatch(line)) {
          violations.add(
            Violation(
              rel,
              n,
              'S1',
              'print/debugPrint is not allowed. Use SafeLog (it hides secrets and is silent in release).',
            ),
          );
        }

        // S3: no plain-HTTP addresses.
        if (line.contains('http://')) {
          violations.add(
            Violation(
              rel,
              n,
              'S3',
              'Use https:// - plain http is not allowed.',
            ),
          );
        }

        // S4: secrets are never interpolated into text outside networking.
        if (!inNetworking && _secretInterpolation.hasMatch(line)) {
          violations.add(
            Violation(
              rel,
              n,
              'S4',
              'A secret-looking value is being put into text. Secrets may only be used inside lib/networking/.',
            ),
          );
        }

        // S5: raw errors never go straight to the screen.
        if (isUi && _rawErrorInterpolation.hasMatch(line)) {
          violations.add(
            Violation(
              rel,
              n,
              'S5',
              r'Show errors with ${safeMessage(e)}, not $e, so secrets are masked.',
            ),
          );
        }

        // S7: never put a secret on the clipboard.
        if (_clipboardSecret.hasMatch(line)) {
          violations.add(
            Violation(
              rel,
              n,
              'S7',
              'A secret must never be copied to the clipboard.',
            ),
          );
        }

        // S6: a masked text field needs the screenshot guard.
        if (isUi &&
            line.contains('obscureText:') &&
            !text.contains('SecureScreen')) {
          violations.add(
            Violation(
              rel,
              n,
              'S6',
              'Screens with a masked field must be wrapped in SecureScreen.',
            ),
          );
        }
      }
    }
  } else {
    violations.add(
      const Violation(
        'lib',
        0,
        'P0',
        'lib/ folder not found. Run this from the project root.',
      ),
    );
  }

  // ---- Repository hygiene ---------------------------------------------------
  violations.addAll(_gitignoreViolations(rootPath));
  violations.addAll(await _trackedFileViolations(rootPath));

  // ---- Android platform settings -------------------------------------------
  violations.addAll(_androidViolations(rootPath));

  return violations;
}

List<Violation> _gitignoreViolations(String root) {
  final lines = <String>{};
  for (final path in ['$root/.gitignore', '$root/android/.gitignore']) {
    final file = File(path);
    if (!file.existsSync()) continue;
    for (var line in file.readAsLinesSync()) {
      line = line.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      line = line
          .replaceFirst(RegExp(r'^/+'), '')
          .replaceFirst(RegExp(r'^\*\*/'), '');
      lines.add(line);
    }
  }
  if (!File('$root/.gitignore').existsSync()) {
    return [const Violation('.gitignore', 0, 'G1', 'No .gitignore found.')];
  }

  final out = <Violation>[];
  _gitignoreRequired.forEach((name, accepted) {
    if (!accepted.any(lines.contains)) {
      out.add(
        Violation(
          '.gitignore',
          0,
          'G1',
          'Add "$name" so secrets and machine-specific files are never committed.',
        ),
      );
    }
  });
  return out;
}

/// Pure helper so it can be tested without git.
List<Violation> trackedSecretViolations(Iterable<String> trackedPaths) {
  final out = <Violation>[];
  for (final path in trackedPaths) {
    final p = _norm(path);
    if (_trackedSecretFiles.any((re) => re.hasMatch(p))) {
      out.add(
        Violation(
          p,
          0,
          'G2',
          'This file is tracked by git but should never be committed. Run: git rm --cached "$p"',
        ),
      );
    }
  }
  return out;
}

Future<List<Violation>> _trackedFileViolations(String root) async {
  try {
    if (!Directory('$root/.git').existsSync()) return [];
    final result = await Process.run('git', [
      'ls-files',
    ], workingDirectory: root);
    if (result.exitCode != 0) return [];
    return trackedSecretViolations(
      (result.stdout as String).split('\n').where((l) => l.trim().isNotEmpty),
    );
  } catch (_) {
    return []; // git not available: skip
  }
}

List<Violation> _androidViolations(String root) {
  final out = <Violation>[];
  const manifestPath = 'android/app/src/main/AndroidManifest.xml';
  final manifest = File('$root/$manifestPath');

  if (!manifest.existsSync()) {
    out.add(
      const Violation(manifestPath, 0, 'A1', 'AndroidManifest.xml not found.'),
    );
  } else {
    final text = manifest.readAsStringSync();
    void need(String needle, String why) {
      if (!text.contains(needle)) {
        out.add(Violation(manifestPath, 0, 'A1', why));
      }
    }

    need(
      'android:allowBackup="false"',
      'Add android:allowBackup="false" to <application> so app data is never backed up to the cloud.',
    );
    need(
      'android:usesCleartextTraffic="false"',
      'Add android:usesCleartextTraffic="false" to <application> so plain-HTTP traffic is blocked.',
    );
    need(
      'android:dataExtractionRules="@xml/data_extraction_rules"',
      'Add android:dataExtractionRules="@xml/data_extraction_rules" to <application>.',
    );
    need(
      'android.permission.INTERNET',
      'Add the INTERNET permission, or release builds cannot reach the AI provider.',
    );
    if (text.contains('android:debuggable="true"')) {
      out.add(
        const Violation(
          manifestPath,
          0,
          'A1',
          'android:debuggable must not be true.',
        ),
      );
    }
  }

  const rulesPath = 'android/app/src/main/res/xml/data_extraction_rules.xml';
  if (!File('$root/$rulesPath').existsSync()) {
    out.add(
      const Violation(
        rulesPath,
        0,
        'A1',
        'Missing. It excludes app data from backups and device transfers.',
      ),
    );
  }

  // A2: the native half of the screenshot guard.
  final kotlinDir = Directory('$root/android/app/src/main/kotlin');
  var hasGuard = false;
  if (kotlinDir.existsSync()) {
    for (final f in kotlinDir.listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('MainActivity.kt') &&
          f.readAsStringSync().contains('tribebuilder/secure_screen')) {
        hasGuard = true;
      }
    }
  }
  if (!hasGuard) {
    out.add(
      const Violation(
        'android/app/src/main/kotlin/.../MainActivity.kt',
        0,
        'A2',
        'MainActivity.kt is missing the secure_screen channel, so screenshots are not blocked on the key screen.',
      ),
    );
  }
  return out;
}

// ---------------------------------------------------------------------------
// Self-test: proves each rule fires on bad code and stays quiet on good code.
// ---------------------------------------------------------------------------

const _goodManifest = '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET"/>
  <application
      android:allowBackup="false"
      android:dataExtractionRules="@xml/data_extraction_rules"
      android:usesCleartextTraffic="false"
      android:label="app">
  </application>
</manifest>
''';

const _goodGitignore = '''
.env
*.jks
*.keystore
*.p12
*.pem
key.properties
local.properties
secrets.json
''';

void _write(Directory root, String rel, String content) {
  final file = File('${root.path}/$rel');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

void _cleanProject(Directory root) {
  _write(root, '.gitignore', _goodGitignore);
  _write(root, 'android/app/src/main/AndroidManifest.xml', _goodManifest);
  _write(
    root,
    'android/app/src/main/res/xml/data_extraction_rules.xml',
    '<data-extraction-rules/>',
  );
  _write(
    root,
    'android/app/src/main/kotlin/com/x/MainActivity.kt',
    'class MainActivity { val c = "tribebuilder/secure_screen" }',
  );
  _write(root, 'lib/security/safe_log.dart', "void d() { debugPrint('x'); }");
  _write(
    root,
    'lib/screens/ok.dart',
    "import '../services/thing.dart';\nclass A { void f() { var m = safeMessage(e); } }",
  );
  _write(
    root,
    'lib/services/thing.dart',
    "import '../models/m.dart';\nconst x = 1;",
  );
  _write(root, 'lib/models/m.dart', 'const y = 2;');
}

/// Returns a list of problems with the checker itself (empty = it works).
Future<List<String>> selfTest() async {
  final problems = <String>[];
  final temp = Directory.systemTemp.createTempSync('privacy_selftest_');

  Future<Set<String>> rulesFor(void Function(Directory) arrange) async {
    final dir = Directory(
      '${temp.path}/p${DateTime.now().microsecondsSinceEpoch}',
    )..createSync();
    _cleanProject(dir);
    arrange(dir);
    return (await findViolations(dir)).map((v) => v.rule).toSet();
  }

  final cases = <String, MapEntry<String, void Function(Directory)>>{
    'clean project': MapEntry('', (_) {}),
    'HTTP package in a screen': MapEntry(
      'L1',
      (d) =>
          _write(d, 'lib/screens/a.dart', "import 'package:http/http.dart';"),
    ),
    'HTTP package outside networking': MapEntry(
      'P2',
      (d) =>
          _write(d, 'lib/services/a.dart', "import 'package:http/http.dart';"),
    ),
    'print call': MapEntry(
      'S1',
      (d) => _write(d, 'lib/services/a.dart', "void f() { print('x'); }"),
    ),
    'debugPrint call': MapEntry(
      'S1',
      (d) => _write(d, 'lib/screens/a.dart', "void f() { debugPrint('x'); }"),
    ),
    'hard-coded key': MapEntry(
      'S2',
      (d) => _write(
        d,
        'lib/services/a.dart',
        "const k = 'sk-ABCDEFGHIJKLMNOPQRSTUVWXYZ0123';",
      ),
    ),
    'plain http url': MapEntry(
      'S3',
      (d) =>
          _write(d, 'lib/services/a.dart', "const u = 'http://example.com';"),
    ),
    'secret in a string': MapEntry(
      'S4',
      (d) => _write(d, 'lib/screens/a.dart', "var t = 'key is \$apiKey';"),
    ),
    'raw error on screen': MapEntry(
      'S5',
      (d) => _write(d, 'lib/screens/a.dart', "var t = 'failed: \$e';"),
    ),
    'masked field without guard': MapEntry(
      'S6',
      (d) => _write(
        d,
        'lib/screens/a.dart',
        'var f = TextField(obscureText: true);',
      ),
    ),
    'secret on clipboard': MapEntry(
      'S7',
      (d) => _write(
        d,
        'lib/screens/a.dart',
        'void f() { Clipboard.setData(ClipboardData(text: apiKey)); }',
      ),
    ),
    'service imports a screen': MapEntry(
      'L2',
      (d) => _write(d, 'lib/services/a.dart', "import '../screens/x.dart';"),
    ),
    'plugin outside its home': MapEntry(
      'P1',
      (d) => _write(
        d,
        'lib/services/a.dart',
        "import 'package:shared_preferences/shared_preferences.dart';",
      ),
    ),
    'gitignore missing .jks': MapEntry(
      'G1',
      (d) => _write(d, '.gitignore', _goodGitignore.replaceAll('*.jks\n', '')),
    ),
    'backup left on': MapEntry(
      'A1',
      (d) => _write(
        d,
        'android/app/src/main/AndroidManifest.xml',
        _goodManifest.replaceAll('android:allowBackup="false"', ''),
      ),
    ),
    'native guard missing': MapEntry(
      'A2',
      (d) => _write(
        d,
        'android/app/src/main/kotlin/com/x/MainActivity.kt',
        'class MainActivity',
      ),
    ),
  };

  for (final entry in cases.entries) {
    final expected = entry.value.key;
    final found = await rulesFor(entry.value.value);
    if (expected.isEmpty) {
      if (found.isNotEmpty) {
        problems.add('"${entry.key}" should be clean but reported $found');
      }
    } else if (!found.contains(expected)) {
      problems.add(
        '"${entry.key}" should trigger $expected but reported $found',
      );
    }
  }

  final tracked = trackedSecretViolations([
    'lib/main.dart',
    'android/local.properties',
    'app/release.jks',
    '.env',
    'config/secrets.json',
  ]).map((v) => v.file).toSet();
  for (final expected in [
    'android/local.properties',
    'app/release.jks',
    '.env',
    'config/secrets.json',
  ]) {
    if (!tracked.contains(expected)) {
      problems.add('tracked-file check missed $expected');
    }
  }
  if (tracked.contains('lib/main.dart')) {
    problems.add('tracked-file check flagged an ordinary file');
  }

  temp.deleteSync(recursive: true);
  return problems;
}

Future<void> main(List<String> args) async {
  if (args.contains('--self-test')) {
    final problems = await selfTest();
    if (problems.isEmpty) {
      stdout.writeln(
        'Self-test passed: every rule fires on bad code and stays quiet on good code.',
      );
      return;
    }
    stderr.writeln('Self-test FAILED:');
    for (var p in problems) {
      stderr.writeln('  - $p');
    }
    exit(1);
  }

  final root = Directory(args.isNotEmpty ? args.first : '.');
  final violations = await findViolations(root);
  if (violations.isEmpty) {
    stdout.writeln('Privacy checks passed.');
    return;
  }
  stderr.writeln('${violations.length} privacy/layering problem(s):\n');
  for (final v in violations) {
    stderr.writeln('  $v');
  }
  stderr.writeln(
    '\nSee docs/PRIVACY_AND_SECURITY.md for what each rule means.',
  );
  exit(1);
}
