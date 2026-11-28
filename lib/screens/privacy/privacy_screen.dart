import 'package:flutter/material.dart';

import '../../security/redaction.dart';
import '../../theme/app_colors.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/section_label.dart';

/// "Privacy & data": a plain-language list of what this app keeps, where it
/// keeps it, and who can see it, plus a button that erases all of it.
///
/// Keep this list in step with docs/PRIVACY_AND_SECURITY.md. If a new kind
/// of private data is added to the app, it must be listed here too.
class PrivacyScreen extends StatefulWidget {
  /// Erases everything on this device. Throws if it could not.
  final Future<void> Function() onEraseAll;

  const PrivacyScreen({super.key, required this.onEraseAll});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _confirmAndErase() async {
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Erase all data on this device?'),
        content: const Text(
          'This deletes your API keys, your persona and every scheduled post. It can\'t be undone, and you\'ll go through setup again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Erase everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onEraseAll();
      // The app is back at setup now; close this screen too.
      navigator.popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = safeMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            GradientHeader(
              title: 'Privacy & data',
              subtitle: 'What is stored, and where',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                primary: false,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                children: [
                  const SectionLabel('On this device'),
                  const SizedBox(height: 10),
                  const _DataCard(
                    title: 'API keys',
                    body:
                        'Locked in your phone\'s encrypted storage. Shown only as the last four characters, never copied or shared. Sent only to the AI company you chose, when you generate a post.',
                  ),
                  const _DataCard(
                    title: 'Connected account keys',
                    body:
                        'The keys and tokens you add for Instagram, TikTok, YouTube and the rest. Locked in encrypted storage like your AI keys, and shown only as the last four characters. Nothing is sent to those platforms yet, because direct posting is not switched on.',
                  ),
                  const _DataCard(
                    title: 'Your persona',
                    body:
                        'Stage name, writing samples, platforms and AI choice. Encrypted on this device. Your writing samples are included when a post is generated, so it sounds like you.',
                  ),
                  const _DataCard(
                    title: 'Scheduled posts',
                    body:
                        'Captions, platforms and times. Encrypted on this device and never uploaded.',
                  ),
                  const _DataCard(
                    title: 'Drafts in progress',
                    body:
                        'Kept in memory only. They are not saved, and disappear when the app closes.',
                  ),
                  const SizedBox(height: 14),
                  const SectionLabel('What leaves this device'),
                  const SizedBox(height: 10),
                  const _DataCard(
                    title: 'Only AI requests you start',
                    body:
                        'When you tap Generate, your idea and persona go to the AI company you picked, using your own key. Nothing is sent to TribeBuilder servers in this version, and there is no tracking or analytics.',
                  ),
                  const SizedBox(height: 14),
                  const SectionLabel('Your control'),
                  const SizedBox(height: 10),
                  const Text(
                    'App backups are turned off for this app, and screenshots are blocked on the key screen.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.gradientStart,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  SecondaryButton(
                    label: 'Erase all data on this device',
                    icon: Icons.delete_outline,
                    onPressed: _busy ? null : _confirmAndErase,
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

class _DataCard extends StatelessWidget {
  final String title;
  final String body;

  const _DataCard({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
