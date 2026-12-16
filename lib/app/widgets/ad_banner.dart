import 'package:material_ui/material_ui.dart';

import '../app_services.dart';

/// Banner ad slot at the bottom of a screen. Shown on every screen except
/// Home and Splash. Renders nothing outside the app shell (widget tests).
class AdBanner extends StatelessWidget {
  const AdBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.maybeOf(context);
    if (services == null) return const SizedBox.shrink();
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Center(heightFactor: 1, child: services.ads.banner(context)),
      ),
    );
  }
}
