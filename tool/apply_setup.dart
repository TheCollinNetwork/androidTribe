// One-time setup helper for the privacy update.
//
// Run from the project root:
//     dart run tool/apply_setup.dart            (shows what it WOULD change)
//     dart run tool/apply_setup.dart --apply    (makes the changes)
//
// It does only the edits that can't ship inside the zip because they change
// files you already have:
//   * AndroidManifest.xml: INTERNET permission, backups off, no plain HTTP,
//     and the backup-exclusion rules.
//   * .gitignore: lines that keep secrets out of git.
//   * Removes two files that are now stale (listed below).
// It never touches anything else, and running it twice changes nothing more.
// Review the result with `git diff`.
import 'dart:io';

const manifestPath = 'android/app/src/main/AndroidManifest.xml';
const _internetPermission = 'android.permission.INTERNET';

const _applicationAttributes = <String, String>{
  'android:allowBackup': 'false',
  'android:dataExtractionRules': '@xml/data_extraction_rules',
  'android:usesCleartextTraffic': 'false',
};

const _gitignoreLines = <String, List<String>>{
  '.env': ['.env', '.env*', '*.env'],
  '*.p12': ['*.p12'],
  '*.pem': ['*.pem'],
  'secrets.json': ['secrets.json'],
};

/// The old home of the network client; it now lives in lib/networking/.
const _movedFile = 'lib/services/llm_client.dart';

/// The default test that ships with `flutter create` still tests the counter
/// demo and fails once the app is replaced.
const _templateTest = 'test/widget_test.dart';
const _templateTestMarker = 'Counter increments smoke test';

class PatchResult {
  final String text;
  final List<String> changes;

  const PatchResult(this.text, this.changes);
}

/// Returns the manifest with the privacy settings in place, and a plain
/// description of each change. Safe to run on an already-patched manifest.
PatchResult patchManifest(String original) {
  final newline = original.contains('\r\n') ? '\r\n' : '\n';
  var text = original;
  final changes = <String>[];

  if (!text.contains('<application')) {
    throw const FormatException(
      'No <application> tag found in AndroidManifest.xml.',
    );
  }

  for (final entry in _applicationAttributes.entries) {
    final existing = RegExp('${RegExp.escape(entry.key)}\\s*=\\s*"([^"]*)"');
    final match = existing.firstMatch(text);
    if (match != null) {
      if (match.group(1) != entry.value) {
        text = text.replaceRange(
          match.start,
          match.end,
          '${entry.key}="${entry.value}"',
        );
        changes.add(
          'Change ${entry.key} from "${match.group(1)}" to "${entry.value}"',
        );
      }
    } else {
      final at = text.indexOf('<application') + '<application'.length;
      text = text.replaceRange(
        at,
        at,
        '$newline        ${entry.key}="${entry.value}"',
      );
      changes.add('Add ${entry.key}="${entry.value}" to <application>');
    }
  }

  if (!text.contains(_internetPermission)) {
    final appIndex = text.indexOf('<application');
    final lineStart = text.lastIndexOf('\n', appIndex) + 1;
    var indent = text.substring(lineStart, appIndex);
    if (indent.trim().isNotEmpty) indent = '    ';
    text = text.replaceRange(
      lineStart,
      lineStart,
      '$indent<uses-permission android:name="$_internetPermission"/>$newline',
    );
    changes.add('Add the INTERNET permission');
  }

  return PatchResult(text, changes);
}

/// Returns the .gitignore with any missing secret-protecting lines appended,
/// or null if nothing is missing.
String? patchGitignore(String original) {
  final present = <String>{};
  for (var line in original.split('\n')) {
    line = line.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    present.add(
      line.replaceFirst(RegExp(r'^/+'), '').replaceFirst(RegExp(r'^\*\*/'), ''),
    );
  }

  final missing = <String>[
    for (final entry in _gitignoreLines.entries)
      if (!entry.value.any(present.contains)) entry.key,
  ];
  if (missing.isEmpty) return null;

  final newline = original.contains('\r\n') ? '\r\n' : '\n';
  final buffer = StringBuffer(original);
  if (original.isNotEmpty && !original.endsWith('\n')) buffer.write(newline);
  buffer.write(
    '$newline# Secrets and machine-specific files (see docs/PRIVACY_AND_SECURITY.md)$newline',
  );
  for (final line in missing) {
    buffer.write('$line$newline');
  }
  return buffer.toString();
}

Future<int> main(List<String> args) async {
  final apply = args.contains('--apply');
  var problems = 0;
  var anyChange = false;
  void say(String message) => stdout.writeln('  $message');

  stdout.writeln(
    apply
        ? 'Applying setup...'
        : 'Dry run. Nothing will be changed (add --apply to make the changes).',
  );

  // ---- manifest -------------------------------------------------------------
  final manifest = File(manifestPath);
  if (!manifest.existsSync()) {
    say('PROBLEM: $manifestPath not found. Run this from the project root.');
    problems++;
  } else {
    try {
      final result = patchManifest(manifest.readAsStringSync());
      if (result.changes.isEmpty) {
        say('AndroidManifest.xml: already set up.');
      } else {
        anyChange = true;
        for (final c in result.changes) {
          say('${apply ? '[done]  ' : '[to do] '} AndroidManifest.xml: $c');
        }
        if (apply) manifest.writeAsStringSync(result.text);
      }
    } on FormatException catch (e) {
      say('PROBLEM: ${e.message}');
      problems++;
    }
  }

  // ---- .gitignore -----------------------------------------------------------
  final gitignore = File('.gitignore');
  final gitignoreText = gitignore.existsSync()
      ? gitignore.readAsStringSync()
      : '';
  final patchedGitignore = patchGitignore(gitignoreText);
  if (patchedGitignore == null) {
    say('.gitignore: already set up.');
  } else {
    anyChange = true;
    say(
      '${apply ? '[done]  ' : '[to do] '} .gitignore: add the missing secret-protecting lines',
    );
    if (apply) gitignore.writeAsStringSync(patchedGitignore);
  }

  // ---- stale files ----------------------------------------------------------
  final moved = File(_movedFile);
  if (moved.existsSync()) {
    anyChange = true;
    say(
      '${apply ? '[done]  ' : '[to do] '} $_movedFile: remove (the client now lives in lib/networking/)',
    );
    if (apply) moved.deleteSync();
  }

  final template = File(_templateTest);
  if (template.existsSync() &&
      template.readAsStringSync().contains(_templateTestMarker)) {
    anyChange = true;
    say(
      '${apply ? '[done]  ' : '[to do] '} $_templateTest: remove (it still tests the template counter app)',
    );
    if (apply) template.deleteSync();
  }

  if (Directory('lib/lib').existsSync()) {
    say(
      'WARNING: lib/lib exists. The files were extracted one folder too deep. Move its contents into lib/ and delete lib/lib. (Not changed.)',
    );
    problems++;
  }

  stdout.writeln('');
  if (problems > 0) {
    stdout.writeln('Finished with $problems problem(s) to look at.');
    return 1;
  }
  if (!anyChange) {
    stdout.writeln('Nothing to do. Everything is already set up.');
  } else if (apply) {
    stdout.writeln('Done. Review with: git diff');
  } else {
    stdout.writeln('Run again with --apply to make these changes.');
  }
  return 0;
}
