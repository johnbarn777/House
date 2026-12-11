import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/firebase_providers.dart';
import 'package:flutter_app/core/theme/app_theme.dart';
import 'package:flutter_app/features/rewards/rewards_sheet.dart';
import 'package:flutter_app/features/time_off/time_off_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../demo/main.dart';

void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('users').doc('demo-ava').set({
      'displayName': 'Ava Stone',
      'doubloons': 340,
      'lifetimePoints': 1240,
      'inventory': {'veto_card': 1},
    });
  });

  Future<void> open(
    WidgetTester tester,
    Future<void> Function(BuildContext) show,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          authStateProvider.overrideWith((ref) => Stream.value(DemoUser())),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => show(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<Map<String, dynamic>> ava() async =>
      (await db.collection('users').doc('demo-ava').get()).data()!;

  testWidgets('shows the balance and what you own', (tester) async {
    await open(tester, showRewardsSheet);
    expect(find.text('340'), findsOneWidget);
    expect(find.textContaining('1,240 earned in all'), findsOneWidget);
    expect(find.textContaining('You have 1'), findsOneWidget);
    expect(find.textContaining('None yet'), findsOneWidget);
  });

  testWidgets('buying takes two taps, like the App Store', (tester) async {
    await open(tester, showRewardsSheet);
    await tester.tap(find.byKey(const ValueKey('buy-veto_card')));
    await tester.pumpAndSettle();
    expect((await ava())['doubloons'], 340);
    expect(find.text('Buy'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('buy-veto_card')));
    await tester.pumpAndSettle();
    final data = await ava();
    expect(data['doubloons'], 190);
    expect(data['inventory'], {'veto_card': 2});
    expect(find.text('You bought a Pass'), findsOneWidget);
  });

  testWidgets("you can't buy what you can't afford", (tester) async {
    await open(tester, showRewardsSheet);
    await tester.tap(find.byKey(const ValueKey('buy-skip_pass')));
    await tester.pumpAndSettle();
    expect(find.text('Buy'), findsNothing);
    expect((await ava())['doubloons'], 340);
  });

  testWidgets('time off starts and ends, with Undo', (tester) async {
    await open(tester, showTimeOffSheet);
    expect(find.text('Pick a date'), findsOneWidget);
    await tester.tap(find.text('A week'));
    await tester.pumpAndSettle();
    expect(await ava(), contains('awayUntil'));
    expect(find.textContaining('Time off · Back'), findsOneWidget);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text("I'm back"), findsOneWidget);
    await tester.tap(find.text("I'm back"));
    await tester.pumpAndSettle();
    expect(await ava(), isNot(contains('awayUntil')));
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
