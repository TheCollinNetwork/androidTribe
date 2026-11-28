import 'package:flutter/services.dart';

/// Turns Android's "secure window" on and off. While it's on, screenshots,
/// screen recordings and the Recents thumbnail all show a blank screen.
///
/// Several screens can ask at once; protection stays on until the last one
/// lets go. If the native side isn't set up (see MainActivity.kt) this does
/// nothing and the app keeps working.
class ScreenGuard {
  ScreenGuard._();

  static const MethodChannel _channel = MethodChannel('tribebuilder/secure_screen');
  static int _holders = 0;

  static Future<void> acquire() async {
    _holders++;
    if (_holders == 1) await _set(true);
  }

  static Future<void> release() async {
    if (_holders > 0) _holders--;
    if (_holders == 0) await _set(false);
  }

  static Future<void> _set(bool secure) async {
    try {
      await _channel.invokeMethod<void>('setSecure', secure);
    } on MissingPluginException {
      // native side not installed in this build
    } on PlatformException {
      // can't change the window flag right now
    }
  }
}
