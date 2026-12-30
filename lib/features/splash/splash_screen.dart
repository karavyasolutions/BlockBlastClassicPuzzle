import 'package:material_ui/material_ui.dart';

import '../../app/app_router.dart';
import '../../app/app_services.dart';
import '../../app/theme/game_colors.dart';
import '../../app/widgets/brand_scene.dart';
import '../../app/widgets/floating_blocks.dart';
import '../../app/widgets/game_logo.dart';

/// Shows the logo and a piece dropping into the board while local data
/// loads, then goes to Home — or to the
/// How To Play tutorial on first launch.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.services,
    this.minDuration = const Duration(milliseconds: 1200),
  });

  /// Completes when storage is loaded (owned by the app).
  final Future<AppServices> services;

  /// Minimum display time so the logo animation is seen.
  final Duration minDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();
  late final _logoIn = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, 0.6, curve: Curves.easeOutBack),
  );
  late final _drop = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.25, 1),
  );

  @override
  void initState() {
    super.initState();
    _continue();
  }

  Future<void> _continue() async {
    final results = await Future.wait<Object?>([
      widget.services,
      Future<void>.delayed(widget.minDuration),
    ]);
    if (!mounted) return;
    final services = results.first! as AppServices;
    Navigator.of(context).pushReplacement(
      services.settings.tutorialSeen
          ? AppRoutes.home()
          : AppRoutes.howToPlay(firstLaunch: true),
    );
  }

  @override
  void dispose() {
    _logoIn.dispose();
    _drop.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: BrandScene.gradient),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FloatingBlocks(animate: animate, opacity: 0.55),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  ScaleTransition(
                    scale: _logoIn,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 32),
                      child: GameLogo(size: 64),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Flexible(
                    flex: 12,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: BrandDropScene(
                        drop: animate ? _drop : kAlwaysCompleteAnimation,
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                  const SizedBox.square(
                    dimension: 36,
                    child: CircularProgressIndicator(
                      color: GameColors.outlineNavy,
                      strokeWidth: 4,
                      semanticsLabel: 'Loading',
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
