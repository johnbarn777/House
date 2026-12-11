import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/firebase_providers.dart';
import 'package:flutter_app/core/providers/houses_provider.dart';
import 'package:flutter_app/core/theme/app_theme.dart';
import 'package:flutter_app/features/houses/screens/house_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../demo/main.dart';

class _Lighthouse extends CurrentHouseIdNotifier {
  @override
  String? build() => 'K7Q2XM';
}

/// The House screen against the demo's sample house in an in-memory
/// Firestore, so every section reads real models through real providers.
void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await seedDemoHouse(db, DateTime.now());
  });

  Future<void> pump(WidgetTester tester) async {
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
        child: MaterialApp(theme: AppTheme.light, home: const HouseScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(finder, 200, scrollable: list);
    // Centre it, so it's clear of the screen edges whatever the page length.
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the house, its pinned note and people', (tester) async {
    await pump(tester);
    expect(find.text('The Lighthouse'), findsOneWidget);
    expect(find.textContaining('4 PEOPLE · CODE K7Q2XM'), findsOneWidget);
    expect(find.text('Landlord visiting Friday, 10 AM'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Ava Stone'), findsOneWidget);
    expect(find.textContaining('next: '), findsWidgets);
  });

  testWidgets('ticking a shopping item takes it off, Undo puts it back', (
    tester,
  ) async {
    await pump(tester);
    await scrollTo(tester, find.text('Milk'));
    expect(find.text('3 to buy'), findsOneWidget);

    await tester.tap(find.text('Milk'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsNothing);
    expect(find.text('2 to buy'), findsOneWidget);
    expect(find.text('Bought Milk'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('3 to buy'), findsOneWidget);
  });

  testWidgets('a pinned note opens its sheet and can be unpinned', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Landlord visiting Friday, 10 AM'));
    await tester.pumpAndSettle();
    expect(find.text('Unpin'), findsOneWidget);

    await tester.tap(find.text('Unpin'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Landlord visiting Friday, 10 AM'));
    expect(find.text('Unpinned'), findsOneWidget);
    expect(find.byIcon(Icons.push_pin_outlined), findsNothing);
  });

  testWidgets('invite sheet shows the code', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Invite someone'));
    await tester.pumpAndSettle();
    expect(find.text('Invite to The Lighthouse'), findsOneWidget);
    expect(find.text('Copy code'), findsOneWidget);
  });
}
