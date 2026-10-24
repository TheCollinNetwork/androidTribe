import 'package:flutter/material.dart';

import 'models/onboarding_data.dart';
import 'repositories/local_onboarding_repository.dart';
import 'repositories/onboarding_repository.dart';
import 'screens/dashboard/dashboard_shell.dart';
import 'screens/onboarding/onboarding_screen.dart';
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
/// dashboard once their setup has been saved.
class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  // Swap for a remote repository when you have a real backend.
  final OnboardingRepository _repository = LocalOnboardingRepository();

  OnboardingData? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedProfile();
  }

  Future<void> _loadSavedProfile() async {
    OnboardingData? saved;
    try {
      saved = await _repository.load();
    } catch (_) {
      saved = null; // unreadable save -> just run onboarding again
    }
    if (!mounted) return;
    setState(() {
      _profile = saved;
      _loading = false;
    });
  }

  Future<void> _resetOnboarding() async {
    await _repository.clear();
    if (!mounted) return;
    setState(() => _profile = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final profile = _profile;
    if (profile == null) {
      return OnboardingScreen(
        repository: _repository,
        onComplete: (data) => setState(() => _profile = data),
      );
    }

    return DashboardShell(
      profile: profile,
      onResetOnboarding: _resetOnboarding,
    );
  }
}
