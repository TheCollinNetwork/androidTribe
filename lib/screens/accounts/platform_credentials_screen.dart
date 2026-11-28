import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/platform_connection.dart';
import '../../security/redaction.dart';
import '../../security/secure_screen.dart';
import '../../services/platform_credentials.dart';
import '../../theme/app_colors.dart';
import '../../theme/platform_colors.dart';
import '../../utils/date_format.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_input.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/platform_dot.dart';
import '../../widgets/section_label.dart';
import '../walkthrough/walkthrough_screen.dart';

/// Add, replace or remove the API keys for one platform. Only the fields
/// that platform actually needs are shown, and secret ones stay masked.
class PlatformCredentialsScreen extends StatefulWidget {
  final PlatformCredentialStore store;
  final PlatformSpec spec;

  const PlatformCredentialsScreen({
    super.key,
    required this.store,
    required this.spec,
  });

  @override
  State<PlatformCredentialsScreen> createState() => _PlatformCredentialsScreenState();
}

class _PlatformCredentialsScreenState extends State<PlatformCredentialsScreen> {
  late final Map<String, TextEditingController> _controllers = {
    for (final f in widget.spec.fields) f.key: TextEditingController(),
  };
  late final Map<String, bool> _obscure = {
    for (final f in widget.spec.fields) f.key: true,
  };

  /// Only the last four characters of saved secrets are ever kept here.
  final Map<String, String> _tails = {};
  final Set<String> _savedKeys = {};
  DateTime? _savedAt;

  bool _loading = true;
  bool _busy = false;
  String? _status;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final saved = await widget.store.read(widget.spec.platform);
      _tails.clear();
      _savedKeys.clear();
      for (final c in _controllers.values) {
        c.clear();
      }
      if (saved != null) {
        _savedAt = saved.savedAt;
        for (final field in widget.spec.fields) {
          final value = saved.values[field.key];
          if (value == null || value.isEmpty) continue;
          _savedKeys.add(field.key);
          if (field.secret) {
            _tails[field.key] = saved.maskedTail(field.key);
          } else {
            // Plain identifiers (account IDs) can be shown and edited.
            _controllers[field.key]!.text = value;
          }
        }
      } else {
        _savedAt = null;
      }
    } catch (e) {
      _setStatus('Could not read saved settings: ${safeMessage(e)}', error: true);
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _setStatus(String message, {required bool error}) {
    if (!mounted) return;
    setState(() {
      _status = redactSecrets(message);
      _statusIsError = error;
    });
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      // Fields left empty keep what is already saved, so one value can be
      // replaced without pasting the others again.
      final existing = await widget.store.read(widget.spec.platform);
      final merged = <String, String>{};
      for (final field in widget.spec.fields) {
        final typed = _controllers[field.key]!.text.trim();
        merged[field.key] = typed.isNotEmpty ? typed : (existing?.values[field.key] ?? '');
      }
      await widget.store.save(widget.spec.platform, merged);
      await _load();
      _setStatus('Saved and verified on this device.', error: false);
    } catch (e) {
      _setStatus(safeMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnect() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${platformLabel(widget.spec.platform)} keys?'),
        content: const Text('They will be deleted from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await widget.store.remove(widget.spec.platform);
      await _load();
      _setStatus('Keys removed from this device.', error: false);
    } catch (e) {
      _setStatus('Could not remove the keys: ${safeMessage(e)}', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openGuide() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WalkthroughScreen(
          title: 'Get your ${platformLabel(widget.spec.platform)} keys',
          steps: widget.spec.steps,
          linkUrl: widget.spec.portalUrl,
          finishLabel: 'I have my keys',
        ),
      ),
    );
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: widget.spec.portalUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied. Open it in your browser.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SecureScreen(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              GradientHeader(
                title: platformLabel(widget.spec.platform),
                subtitle: 'Add your keys. They stay on this device.',
                onBack: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildBody(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final hasAnySaved = _savedKeys.isNotEmpty;
    return ListView(
      primary: false,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Row(
          children: [
            PlatformDot(widget.spec.platform),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                hasAnySaved && _savedAt != null
                    ? 'Saved ${formatDay(_savedAt!)}'
                    : 'Not connected yet',
                style: TextStyle(
                  color: hasAnySaved ? AppColors.success : AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (!hasAnySaved) ...[
          AppCard(
            onTap: _openGuide,
            borderColor: AppColors.accentPurple.withValues(alpha: 0.6),
            child: Row(
              children: [
                const Icon(Icons.menu_book_outlined, color: AppColors.accentPurple),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New to this?',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Follow the step-by-step guide to find your keys.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.accentPurple),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
        for (final field in widget.spec.fields) ...[
          SectionLabel(field.label),
          const SizedBox(height: 8),
          _buildField(field),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: GradientButton(
                label: hasAnySaved ? 'Save changes' : 'Save keys',
                loading: _busy,
                onPressed: _busy ? null : _save,
              ),
            ),
          ],
        ),
        if (_status != null) ...[
          const SizedBox(height: 12),
          Text(
            _status!,
            style: TextStyle(
              color: _statusIsError ? AppColors.gradientStart : AppColors.success,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ] else if (hasAnySaved) ...[
          const SizedBox(height: 12),
          const Text(
            '✓ Your keys are stored securely on this device',
            style: TextStyle(color: AppColors.success, fontSize: 12),
          ),
        ],
        if (hasAnySaved)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _busy ? null : _disconnect,
              child: const Text(
                'Remove these keys',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        const SizedBox(height: 14),
        _buildHelpCard(),
        const SizedBox(height: 14),
        _buildLimitCard(),
      ],
    );
  }

  Widget _buildField(CredentialField field) {
    final saved = _savedKeys.contains(field.key);
    final tail = _tails[field.key] ?? '';

    if (!field.secret) {
      return TextField(
        controller: _controllers[field.key],
        autocorrect: false,
        enableSuggestions: false,
        style: const TextStyle(color: Colors.white),
        decoration: appFieldDecoration(hint: field.hint),
      );
    }

    final hint = saved
        ? (tail.isEmpty
            ? 'Saved. Paste a new one to replace it.'
            : 'Saved, ends in $tail. Paste a new one to replace it.')
        : field.hint;

    return TextField(
      controller: _controllers[field.key],
      obscureText: _obscure[field.key] ?? true,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.visiblePassword,
      enableIMEPersonalizedLearning: false,
      style: const TextStyle(color: Colors.white),
      decoration: appFieldDecoration(hint: hint).copyWith(
        suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure[field.key] = !(_obscure[field.key] ?? true)),
          color: AppColors.textSecondary,
          icon: Icon(
            (_obscure[field.key] ?? true)
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }

  Widget _buildHelpCard() {
    final steps = widget.spec.steps;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Where do I find these?',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 20,
                    child: Text(
                      '${i + 1}.',
                      style: const TextStyle(
                        color: AppColors.accentPurple,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      steps[i].title,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          SecondaryButton(
            label: 'Open the step-by-step guide',
            icon: Icons.menu_book_outlined,
            onPressed: _openGuide,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  widget.spec.portalUrl,
                  style: const TextStyle(
                    color: AppColors.accentPurple,
                    fontSize: 12,
                  ),
                ),
              ),
              TextButton(onPressed: _copyLink, child: const Text('Copy link')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLimitCard() {
    return AppCard(
      borderColor: const Color(0xFFFFB020).withValues(alpha: 0.5),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Good to know',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.spec.limitNote,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
