import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/app.dart';
import 'package:jewel_lines/app/app_services.dart';
import 'package:jewel_lines/core/ads/ad_service.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/features/privacy/privacy_policy_screen.dart';
import 'package:jewel_lines/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Block Blast Classic Puzzle',
      packageName: 'test',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  for (final size in const [Size(320, 568), Size(393, 852)]) {
    testWidgets('Privacy Policy opens from Settings at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final store = InMemoryKeyValueStore()..values['tutorial_seen'] = 1;
      await tester.pumpWidget(
        BlockBlastApp(
          loadServices: () async => AppServices.withStore(
            store,
            reduceEffects: true,
            ads: FakeAdService(bannerHeight: 60),
          ),
          splashMinDuration: Duration.zero,
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('settings')));
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('setting-privacy'));
      await tester.scrollUntilVisible(
        row,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.text(PrivacyPolicyScreen.title), findsOneWidget);
      expect(find.text(PrivacyPolicyScreen.intro), findsOneWidget);
      expect(find.byKey(const ValueKey('ad-banner')), findsOneWidget);

      // Every point and the closing lines are reachable by scrolling.
      for (final (i, (heading, _)) in PrivacyPolicyScreen.points.indexed) {
        final f = find.textContaining(
          '${i + 1}. $heading:',
          findRichText: true,
        );
        await tester.scrollUntilVisible(
          f,
          150,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey('privacy-scroll')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(f, findsWidgets);
      }
      await tester.scrollUntilVisible(
        find.text(PrivacyPolicyScreen.copyright),
        150,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('privacy-scroll')),
          matching: find.byType(Scrollable),
        ),
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  }
}
