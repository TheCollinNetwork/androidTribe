import 'package:flutter/material.dart';

import 'models/onboarding_data.dart';
import 'screens/dashboard/dashboard_shell.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'services/app_services.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TribeBuilder',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const _AppRoot(),
    );
  }
}

/// Decides what to show: the onboarding walkthrough for a new user, or the
/// dashboard once their setup has been saved. It also owns the app's
/// services, so there is exactly one set of storage and network objects.
class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  AppServices _services = AppServices.create();

  OnboardingData? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedProfile();
  }

  @override
  void dispose() {
    _services.dispose();
    super.dispose();
  }

  Future<void> _loadSavedProfile() async {
    OnboardingData? saved;
    try {
      saved = await _services.onboarding.load();
    } catch (_) {
      saved = null; // unreadable save -> just run onboarding again
    }
    if (!mounted) return;
    setState(() {
      _profile = saved;
      _loading = false;
    });
  }

  /// Debug-only: forget the persona and run the walkthrough again.
  Future<void> _resetOnboarding() async {
    await _services.onboarding.clear();
    if (!mounted) return;
    setState(() => _profile = null);
  }

  /// Erases keys, persona, scheduled posts and settings from the device,
  /// then starts over with fresh services. Throws if erasing failed, so the
  /// Privacy screen can tell the user.
  Future<void> _eraseAllData() async {
    await _services.eraser.eraseAll();
    if (!mounted) return;

    final old = _services;
    setState(() {
      _services = AppServices.create();
      _profile = null;
    });
    // Let the old screens finish rebuilding before their services close.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final profile = _profile;
    if (profile == null) {
      return OnboardingScreen(
        repository: _services.onboarding,
        onComplete: (data) => setState(() => _profile = data),
      );
    }

    return DashboardShell(
      profile: profile,
      services: _services,
      onResetOnboarding: _resetOnboarding,
      onEraseAllData: _eraseAllData,
    );
  }
}
