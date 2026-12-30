import 'package:material_ui/material_ui.dart';

import '../features/splash/splash_screen.dart';
import '../game/rendering/block_theme.dart';
import 'app_services.dart';
import 'theme/app_theme.dart';

/// Root widget. Local data loads while the splash is visible; every route
/// then gets [AppServices] through [AppScope].
class PlocksyBlocksApp extends StatefulWidget {
  const PlocksyBlocksApp({
    super.key,
    this.loadServices = AppServices.load,
    this.splashMinDuration = const Duration(milliseconds: 1200),
  });

  /// Injectable for tests (e.g. in-memory storage).
  final Future<AppServices> Function() loadServices;
  final Duration splashMinDuration;

  @override
  State<PlocksyBlocksApp> createState() => _PlocksyBlocksAppState();
}

class _PlocksyBlocksAppState extends State<PlocksyBlocksApp>
    with WidgetsBindingObserver {
  late final Future<AppServices> _services;
  AppServices? _loaded;

  @override
  void initState() {
    super.initState();
    _services = widget.loadServices();
    // Registered before the splash listens, so the scope exists by the time
    // the splash navigates on.
    _services.then((s) {
      if (mounted) setState(() => _loaded = s);
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _loaded?.audio.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Music plays only while the app is visible.
    switch (state) {
      case AppLifecycleState.resumed:
        _loaded?.audio.setAppActive(true);
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _loaded?.audio.setAppActive(false);
      case AppLifecycleState.inactive:
        break; // brief interruptions (notification shade) keep the music
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Plocksy Blocks',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (context, child) {
        final services = _loaded;
        if (services == null) return child!;
        return ListenableBuilder(
          listenable: Listenable.merge([services.settings, services.wallet]),
          builder: (context, _) => AppScope(
            services: services,
            child: BlockThemeScope(theme: services.blockTheme, child: child!),
          ),
        );
      },
      home: SplashScreen(
        services: _services,
        minDuration: widget.splashMinDuration,
      ),
    );
  }
}
