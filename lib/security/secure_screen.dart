import 'package:flutter/widgets.dart';

import 'screen_guard.dart';

/// Wrap any screen that shows or accepts secrets (API keys, tokens) in
/// this. While it's on screen, screenshots, recordings and the Recents
/// preview are blocked.
class SecureScreen extends StatefulWidget {
  final Widget child;

  const SecureScreen({super.key, required this.child});

  @override
  State<SecureScreen> createState() => _SecureScreenState();
}

class _SecureScreenState extends State<SecureScreen> {
  @override
  void initState() {
    super.initState();
    ScreenGuard.acquire();
  }

  @override
  void dispose() {
    ScreenGuard.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
