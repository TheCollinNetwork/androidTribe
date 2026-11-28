import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/llm_provider.dart';
import '../../models/onboarding_data.dart';
import '../../services/key_store.dart';
import '../../models/llm_types.dart';
import '../../security/redaction.dart';
import '../../security/secure_screen.dart';
import '../../services/key_tester.dart';
import '../../theme/app_colors.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_input.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/section_label.dart';
import '../walkthrough/walkthrough_screen.dart';

/// "Add your key": pick an AI provider, paste your own API key, test it,
/// save it. The key is kept in the device's encrypted storage.
class ApiKeyScreen extends StatefulWidget {
  final KeyStore keyStore;
  final KeyTester tester;
  final OnboardingData profile;

  const ApiKeyScreen({
    super.key,
    required this.keyStore,
    required this.tester,
    required this.profile,
  });

  @override
  State<ApiKeyScreen> createState() => _ApiKeyScreenState();
}

class _ApiKeyScreenState extends State<ApiKeyScreen> {
  final _keyController = TextEditingController();
  final _modelController = TextEditingController();

  LlmProvider _provider = LlmProvider.claude;
  bool _loading = true;
  bool _busy = false;
  bool _obscure = true;

  /// Last 4 characters of the saved key (never the whole key).
  String? _savedTail;
  bool _hasSavedKey = false;

  String? _status;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _keyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final provider = await resolveProvider(
        widget.keyStore,
        widget.profile.selectedLlm,
      );
      await _loadFieldsFor(provider);
    } catch (e) {
      _setStatus('Could not read saved settings: ${safeMessage(e)}', error: true);
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _loadFieldsFor(LlmProvider provider) async {
    final key = (await widget.keyStore.readKey(provider))?.trim() ?? '';
    final model = await widget.keyStore.readModel(provider);
    if (!mounted) return;
    setState(() {
      _provider = provider;
      _hasSavedKey = key.isNotEmpty;
      _savedTail = key.length >= 8 ? key.substring(key.length - 4) : null;
      _keyController.clear();
      _modelController.text = model ?? '';
      _status = null;
    });
  }

  void _setStatus(String message, {required bool error}) {
    if (!mounted) return;
    setState(() {
      _status = redactSecrets(message);
      _statusIsError = error;
    });
  }

  Future<void> _selectProvider(LlmProvider provider) async {
    if (provider == _provider || _busy) return;
    try {
      await _loadFieldsFor(provider);
      // Switching to a provider that's already set up makes it the active
      // one right away. Just looking at an unset one changes nothing until
      // you save a key for it.
      if (_hasSavedKey) {
        await widget.keyStore.writeActiveProvider(provider);
      }
    } catch (e) {
      _setStatus('Could not switch provider: ${safeMessage(e)}', error: true);
    }
  }

  Future<void> _save() async {
    final key = _keyController.text.trim();
    if (key.isEmpty && !_hasSavedKey) {
      _setStatus('Paste your key first.', error: true);
      return;
    }

    setState(() => _busy = true);
    try {
      if (key.isNotEmpty) {
        await widget.keyStore.writeKey(_provider, key);
      }
      await widget.keyStore.writeModel(_provider, _modelController.text);
      await widget.keyStore.writeActiveProvider(_provider);
      await _loadFieldsFor(_provider);
      _setStatus('Saved and verified on this device.', error: false);
    } catch (e) {
      _setStatus('Could not save: ${safeMessage(e)}', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() async {
    var key = _keyController.text.trim();
    if (key.isEmpty) {
      key = (await widget.keyStore.readKey(_provider))?.trim() ?? '';
    }
    if (key.isEmpty) {
      _setStatus('Paste your key first.', error: true);
      return;
    }

    setState(() => _busy = true);
    try {
      final typedModel = _modelController.text.trim();
      final reply = await widget.tester.test(
        provider: _provider,
        apiKey: key,
        model: typedModel,
      );
      // If the first default wasn't available, show the model that worked
      // so that Save keeps it.
      if (typedModel.isEmpty && reply.model != _provider.defaultModel) {
        _modelController.text = reply.model;
      }
      _setStatus(
        '✓ This key works with ${_provider.displayName} (model: ${reply.model}). Tap Save key to keep it.',
        error: false,
      );
    } on LlmException catch (e) {
      _setStatus(e.message, error: true);
    } catch (e) {
      _setStatus('Test failed: ${safeMessage(e)}', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await widget.keyStore.deleteKey(_provider);
      await _loadFieldsFor(_provider);
      _setStatus('Key removed from this device.', error: false);
    } catch (e) {
      _setStatus('Could not remove the key: ${safeMessage(e)}', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openGuide() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WalkthroughScreen(
          title: 'Get your ${_provider.displayName} key',
          steps: _provider.walkthrough,
          linkUrl: _provider.consoleUrl,
          finishLabel: 'I have my key',
        ),
      ),
    );
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: _provider.consoleUrl));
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
                title: 'Add your key',
                subtitle: 'This powers AI content creation.',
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
    return ListView(
      primary: false,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const SectionLabel('AI provider'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in LlmProvider.values)
              PillChip(
                label: p.displayName,
                selected: p == _provider,
                onTap: () => _selectProvider(p),
              ),
          ],
        ),
        const SizedBox(height: 22),
        const SectionLabel('API key'),
        const SizedBox(height: 10),
        TextField(
          controller: _keyController,
          obscureText: _obscure,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.visiblePassword,
          enableIMEPersonalizedLearning: false,
          style: const TextStyle(color: Colors.white),
          decoration: appFieldDecoration(hint: _provider.keyHint).copyWith(
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              color: AppColors.textSecondary,
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_hasSavedKey)
          Text(
            _savedTail == null
                ? 'A key is saved. Paste a new one to replace it.'
                : 'A key ending in $_savedTail is saved. Paste a new one to replace it.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Test key',
                onPressed: _busy ? null : _test,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GradientButton(
                label: 'Save key',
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
              color: _statusIsError
                  ? AppColors.gradientStart
                  : AppColors.success,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ] else if (_hasSavedKey) ...[
          const SizedBox(height: 12),
          const Text(
            '✓ Your key is stored securely on this device',
            style: TextStyle(color: AppColors.success, fontSize: 12),
          ),
        ],
        if (_hasSavedKey)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _busy ? null : _remove,
              child: const Text(
                'Remove saved key',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        const SizedBox(height: 18),
        _buildHelpCard(),
        const SizedBox(height: 22),
        const SectionLabel('Advanced'),
        const SizedBox(height: 10),
        TextField(
          controller: _modelController,
          autocorrect: false,
          enableSuggestions: false,
          style: const TextStyle(color: Colors.white),
          decoration: appFieldDecoration(
            hint: 'Model (default: ${_provider.defaultModel})',
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Leave blank to use the default. Type a different model name if your provider has retired the default.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Your key stays on this device and is only sent to ${_provider.company} when you generate a post.',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildHelpCard() {
    final steps = _provider.walkthrough;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Where do I find this?',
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
                  _provider.consoleUrl,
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
}
