import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/walkthrough.dart';
import '../../theme/app_colors.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/step_dots.dart';

/// A step-by-step guide, one step per page, for getting an API key or token.
/// Used for the AI providers and for every platform that connects with keys,
/// so all guides look and behave the same.
class WalkthroughScreen extends StatefulWidget {
  final String title;
  final List<WalkthroughStep> steps;

  /// Where to go to start (shown with a copy button on the first step).
  final String? linkUrl;

  /// Label on the last page's button, which closes the guide.
  final String finishLabel;

  const WalkthroughScreen({
    super.key,
    required this.title,
    required this.steps,
    this.linkUrl,
    this.finishLabel = 'Done',
  });

  @override
  State<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends State<WalkthroughScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  bool get _isLast => _page == widget.steps.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int delta) {
    _controller.animateToPage(
      _page + delta,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            GradientHeader(
              title: widget.title,
              subtitle: 'Step ${_page + 1} of ${widget.steps.length}',
              onBack: () => Navigator.of(context).pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 4),
              child: StepDots(count: widget.steps.length, current: _page),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.steps.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) => _StepPage(
                  number: index + 1,
                  step: widget.steps[index],
                  linkUrl: index == 0 ? widget.linkUrl : null,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                children: [
                  if (_page > 0) ...[
                    TextButton(
                      onPressed: () => _go(-1),
                      child: const Text(
                        'Back',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: GradientButton(
                      label: _isLast ? widget.finishLabel : 'Next',
                      onPressed: _isLast ? () => Navigator.of(context).pop() : () => _go(1),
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

class _StepPage extends StatelessWidget {
  final int number;
  final WalkthroughStep step;
  final String? linkUrl;

  const _StepPage({required this.number, required this.step, this.linkUrl});

  Future<void> _copyLink(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: linkUrl!));
    messenger.showSnackBar(
      const SnackBar(content: Text('Link copied. Open it in your browser.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accentPurple,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            step.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            step.body,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.5,
            ),
          ),
          if (linkUrl != null) ...[
            const SizedBox(height: 22),
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      linkUrl!,
                      style: const TextStyle(
                        color: AppColors.accentPurple,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _copyLink(context),
                    child: const Text('Copy link'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
