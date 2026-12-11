import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/firebase_providers.dart';
import 'package:flutter_app/core/providers/houses_provider.dart';
import 'package:flutter_app/core/theme/app_theme.dart';
import 'package:flutter_app/features/houses/screens/house_screen.dart';
import 'package:flutter_app/features/rewards/rewards_sheet.dart';
import 'package:flutter_app/features/time_off/time_off_sheet.dart';
import 'package:flutter_app/features/today/today_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../demo/main.dart';

class _Lighthouse extends CurrentHouseIdNotifier {
  @override
  String? build() => 'K7Q2XM';
}

/// Flutter's accessibility guidelines (44 pt tap targets, labelled buttons,
/// 4.5:1 text contrast) on the main screens and sheets, in light and dark
/// mode, against the demo house.
void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await seedDemoHouse(db, DateTime.now());
  });

  Future<void> pump(WidgetTester tester, Widget home, ThemeMode mode) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          authStateProvider.overrideWith((ref) => Stream.value(DemoUser())),
          currentHouseIdProvider.overrideWith(_Lighthouse.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> meetsAll(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  /// Checks the top of a scrolling screen, then the bottom.
  Future<void> checkScreen(WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    await meetsAll(tester);
    final scroll = find.byType(Scrollable).first;
    for (var i = 0; i < 6; i++) {
      await tester.drag(scroll, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    await meetsAll(tester);
    handle.dispose();
  }

  Widget opener(Future<void> Function(BuildContext) show) => Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => show(context),
          child: const Text('open'),
        ),
      ),
    ),
  );

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    group('${mode.name} mode', () {
      testWidgets('Today', (tester) async {
        await pump(tester, const TodayScreen(), mode);
        expect(find.text('Mop the kitchen'), findsOneWidget);
        await checkScreen(tester);
      });

      testWidgets('House', (tester) async {
        await pump(tester, const HouseScreen(), mode);
        expect(find.text('The Lighthouse'), findsWidgets);
        await checkScreen(tester);
      });

      testWidgets('Rewards sheet', (tester) async {
        await pump(tester, opener(showRewardsSheet), mode);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Spend points'), findsOneWidget);
        final handle = tester.ensureSemantics();
        await meetsAll(tester);
        handle.dispose();
      });

      testWidgets('Time off sheet', (tester) async {
        await pump(tester, opener(showTimeOffSheet), mode);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Pick a date'), findsOneWidget);
        final handle = tester.ensureSemantics();
        await meetsAll(tester);
        handle.dispose();
      });
    });
  }
}
