import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../app/theme/typography.dart';
import '../../app/widgets/ad_banner.dart';
import '../../app/widgets/joy_button.dart';

/// Disclaimer & Privacy Policy, shown from Settings → Help & info.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const title = 'Disclaimer & Privacy Policy';

  static const intro =
      'This application is designed strictly for entertainment purposes only.';

  /// Numbered points: (heading, text).
  static const points = [
    (
      'User Responsibility',
      'You use this application entirely at your own risk. We are not '
          'responsible for any loss, damage or harm resulting from its use, '
          'to the extent permitted by applicable law.',
    ),
    (
      'Advertisements',
      'This application may display advertisements provided by third-party '
          'advertising partners. We are not responsible for third-party '
          'advertisements, products, services or external links.',
    ),
    (
      'Privacy',
      'We respect your privacy. The application or its third-party partners '
          'may collect certain information for advertising, analytics and app '
          'functionality, as described in the applicable privacy policy.',
    ),
    (
      'No Guarantee',
      'We do not guarantee uninterrupted, error-free operation or '
          'availability of the application. We are not liable for technical '
          'issues, device problems or data loss, to the extent permitted by '
          'law.',
    ),
    (
      'Acceptance',
      'By using this application, you agree to this disclaimer and '
          'applicable terms.',
    ),
  ];

  static const closing = 'Thank you for playing! Enjoy responsibly.';
  static const copyright = '©️ All Rights Reserved';

  static const _body = TextStyle(
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w600,
    color: GameColors.outlineNavy,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      body: DecoratedBox(
        decoration: AppTheme.backgroundDecoration,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Privacy Policy',
                          style: TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: GameColors.outlineNavy,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('privacy-scroll'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: GameColors.outlineNavy,
                        width: 3,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            title,
                            style: TextStyle(
                              fontFamily: AppFonts.display,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: GameColors.outlineNavy,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(intro, style: _body),
                          const SizedBox(height: 12),
                          for (final (i, (heading, text)) in points.indexed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text.rich(
                                TextSpan(
                                  style: _body,
                                  children: [
                                    TextSpan(
                                      text: '${i + 1}. $heading: ',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    TextSpan(text: text),
                                  ],
                                ),
                              ),
                            ),
                          const Text(closing, style: _body),
                          const SizedBox(height: 16),
                          const Center(
                            child: Text(
                              copyright,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: GameColors.outlineNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
