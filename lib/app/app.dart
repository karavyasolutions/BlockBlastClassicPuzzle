import 'package:material_ui/material_ui.dart';

import '../features/gameplay/gameplay_screen.dart';
import 'theme/app_theme.dart';

class JewelLinesApp extends StatelessWidget {
  const JewelLinesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jewel Lines',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Splash/Home/navigation arrive in Phase 5; start on gameplay for now.
      home: const GameplayScreen(),
    );
  }
}
