import 'package:flutter/material.dart';

import '../../models/onboarding_data.dart';
import '../../models/platform_connection.dart';
import '../../services/platform_credentials.dart';
import '../../theme/app_colors.dart';
import '../../theme/platform_colors.dart';
import '../../utils/platforms.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/platform_dot.dart';
import '../../widgets/section_label.dart';
import 'platform_credentials_screen.dart';

/// "Connected accounts": every platform the app can connect, grouped by how it
/// connects. Key-based platforms open a form and a step-by-step guide;
/// sign-in platforms never ask for keys.
class ConnectedAccountsScreen extends StatefulWidget {
  final PlatformCredentialStore store;
  final OnboardingData profile;

  const ConnectedAccountsScreen({
    super.key,
    required this.store,
    required this.profile,
  });

  @override
  State<ConnectedAccountsScreen> createState() => _ConnectedAccountsScreenState();
}

class _ConnectedAccountsScreenState extends State<ConnectedAccountsScreen> {
  Set<String> _connected = {};
  bool _loading = true;

  /// The user's own platforms first, then the rest.
  late final List<PlatformSpec> _specs = _orderedSpecs();

  List<PlatformSpec> _orderedSpecs() {
    final mine = orderedPlatforms(widget.profile.selectedPlatforms);
    final ordered = <PlatformSpec>[];
    for (final name in mine) {
      final spec = PlatformCatalog.specFor(name);
      if (spec != null) ordered.add(spec);
    }
    for (final spec in PlatformCatalog.all) {
      if (!ordered.contains(spec)) ordered.add(spec);
    }
    return ordered;
  }

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    Set<String> connected;
    try {
      connected = await widget.store.connectedPlatforms();
    } catch (_) {
      connected = {};
    }
    if (!mounted) return;
    setState(() {
      _connected = connected;
      _loading = false;
    });
  }

  Future<void> _openKeys(PlatformSpec spec) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlatformCredentialsScreen(store: widget.store, spec: spec),
      ),
    );
    await _refresh();
  }

  void _explainSignIn(PlatformSpec spec) {
    final name = platformLabel(spec.platform);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Sign in with $name'),
        content: Text(
          '$name connects by signing in to your account, so there are no keys to enter. Signing in needs TribeBuilder\'s sign-in service, which this Android build doesn\'t have yet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keySpecs = _specs.where((s) => s.usesKeys).toList();
    final signInSpecs = _specs.where((s) => !s.usesKeys).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            GradientHeader(
              title: 'Connected accounts',
              subtitle: 'Save keys now for when direct posting arrives.',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      primary: false,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                      children: [
                        if (keySpecs.isNotEmpty) ...[
                          const SectionLabel('Add your keys'),
                          const SizedBox(height: 4),
                          const Text(
                            'These use keys you create yourself. Each one has a step-by-step guide.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final spec in keySpecs)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _AccountRow(
                                spec: spec,
                                subtitle: _connected.contains(spec.platform)
                                    ? 'Keys saved on this device'
                                    : 'Tap to add keys',
                                badge: _connected.contains(spec.platform) ? 'Saved' : 'Add keys',
                                highlight: _connected.contains(spec.platform),
                                onTap: () => _openKeys(spec),
                              ),
                            ),
                        ],
                        if (signInSpecs.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          const SectionLabel('Sign in'),
                          const SizedBox(height: 4),
                          const Text(
                            'These connect by signing in. There are no keys to enter.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final spec in signInSpecs)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _AccountRow(
                                spec: spec,
                                subtitle: 'Sign-in is not available in this build yet',
                                badge: 'Sign in',
                                highlight: false,
                                onTap: () => _explainSignIn(spec),
                              ),
                            ),
                        ],
                        const SizedBox(height: 10),
                        const Text(
                          "Direct posting isn't switched on yet. Until it is, finish posts with Copy or Share. Saved keys stay encrypted on this device and are only used once posting is turned on.",
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  final PlatformSpec spec;
  final String subtitle;
  final String badge;
  final bool highlight;
  final VoidCallback onTap;

  const _AccountRow({
    required this.spec,
    required this.subtitle,
    required this.badge,
    required this.highlight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          PlatformDot(spec.platform),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  platformLabel(spec.platform),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: highlight ? AppColors.success : AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: highlight
                  ? AppColors.success.withValues(alpha: 0.14)
                  : AppColors.accentPurple.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: highlight
                    ? AppColors.success.withValues(alpha: 0.4)
                    : AppColors.accentPurple.withValues(alpha: 0.5),
              ),
            ),
            child: Text(
              badge,
              style: TextStyle(
                color: highlight ? AppColors.success : Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
