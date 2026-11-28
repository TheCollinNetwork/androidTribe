import 'package:flutter_test/flutter_test.dart';

import '../tool/apply_setup.dart' as setup;

const _templateManifest =
    '''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="androidtribe"
        android:name="\${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity android:name=".MainActivity" android:exported="true"/>
    </application>
</manifest>
''';

void main() {
  test('adds the permission and all three settings to a fresh manifest', () {
    final result = setup.patchManifest(_templateManifest);
    expect(result.text, contains('android:allowBackup="false"'));
    expect(result.text, contains('android:usesCleartextTraffic="false"'));
    expect(
      result.text,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(result.text, contains('android.permission.INTERNET'));
    expect(result.changes.length, equals(4));
    // existing settings and the activity are left alone
    expect(result.text, contains('android:label="androidtribe"'));
    expect(result.text, contains('.MainActivity'));
  });

  test('running it twice changes nothing the second time', () {
    final once = setup.patchManifest(_templateManifest);
    final twice = setup.patchManifest(once.text);
    expect(twice.changes.isEmpty, isTrue);
    expect(twice.text, equals(once.text));
  });

  test('turns backups from on to off instead of adding a duplicate', () {
    final result = setup.patchManifest(
      _templateManifest.replaceFirst(
        '<application',
        '<application android:allowBackup="true"',
      ),
    );
    expect(result.text, contains('android:allowBackup="false"'));
    expect(result.text, isNot(contains('android:allowBackup="true"')));
    expect('android:allowBackup'.allMatches(result.text).length == 1, isTrue);
  });

  test('keeps Windows line endings', () {
    final result = setup.patchManifest(
      _templateManifest.replaceAll('\n', '\r\n'),
    );
    expect(result.text.contains('\r\n'), isTrue);
    expect(result.text.replaceAll('\r\n', '').contains('\n'), isFalse);
  });

  test('does not add a second INTERNET permission', () {
    final withPermission = _templateManifest.replaceFirst(
      '    <application',
      '    <uses-permission android:name="android.permission.INTERNET"/>\n    <application',
    );
    final result = setup.patchManifest(withPermission);
    expect(
      'android.permission.INTERNET'.allMatches(result.text).length == 1,
      isTrue,
    );
  });

  test('refuses a manifest with no application tag', () {
    var failed = false;
    try {
      setup.patchManifest('<manifest/>');
    } on FormatException {
      failed = true;
    }
    expect(failed, isTrue);
  });

  test('adds only the missing .gitignore lines, once', () {
    final patched = setup.patchGitignore(
      'build/\n.env\n/android/key.properties\n',
    );
    expect(patched, isNotNull);
    expect(patched!, contains('*.pem'));
    expect(patched, contains('secrets.json'));
    expect('.env'.allMatches(patched).length == 1, isTrue); // not duplicated
    expect(setup.patchGitignore(patched), isNull);
  });

  test('leaves a complete .gitignore alone', () {
    expect(setup.patchGitignore('.env\n*.p12\n*.pem\nsecrets.json\n'), isNull);
  });
}
