import 'package:material_ui/material_ui.dart';

import '../../app/app_router.dart';
import '../../app/app_services.dart';
import '../../app/widgets/block_buddy.dart';
import '../../app/widgets/floating_blocks.dart';
import '../../app/widgets/game_logo.dart';

/// Shows the logo while local data loads, then goes to Home — or to the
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

  static const Color top = Color(0xFF5B6CFF); // = native launch colour
  static const Color bottom = Color(0xFF9A5CF5);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _logoIn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [SplashScreen.top, SplashScreen.bottom],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FloatingBlocks(animate: animate, opacity: 0.55),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  ScaleTransition(
                    scale: CurvedAnimation(
                      parent: _logoIn,
                      curve: Curves.easeOutBack,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 32),
                      child: GameLogo(size: 64),
                    ),
                  ),
                  const SizedBox(height: 28),
                  BlockBuddy(
                    size: 84,
                    mood: BuddyMood.excited,
                    animate: animate,
                  ),
                  const Spacer(flex: 2),
                  const SizedBox.square(
                    dimension: 36,
                    child: CircularProgressIndicator(
                      color: Colors.white,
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
