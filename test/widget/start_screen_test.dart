import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/firebase_providers.dart';
import 'package:flutter_app/core/providers/houses_provider.dart';
import 'package:flutter_app/core/theme/app_theme.dart';
import 'package:flutter_app/features/onboarding/start_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../demo/main.dart';

/// Join and Start against the demo data in an in-memory Firestore.
void main() {
  late FakeFirebaseFirestore db;
  late ProviderContainer container;
  final me = DemoUser().uid;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await seedDemoHouse(db, DateTime.now());
    await db.collection('houses').doc('PQ7RST').set({
      'houseName': 'Pine House',
      'members': ['demo-sam', 'demo-priya'],
    });
  });

  Future<void> pump(WidgetTester tester, {String at = '/start'}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        authStateProvider.overrideWith((ref) => Stream.value(DemoUser())),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: '/start',
          builder: (_, s) => StartScreen(code: s.uri.queryParameters['code']),
        ),
        GoRoute(path: '/today', builder: (_, _) => const Text('today screen')),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    container.listen(authStateProvider, (_, _) {});
    await tester.pumpAndSettle();
  }

  Future<void> typeCode(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const ValueKey('house-code')), text);
    await tester.pumpAndSettle();
  }

  testWidgets('join: preview the house, then join it', (tester) async {
    await pump(tester);
    expect(find.text('Set up your house'), findsOneWidget);
    expect(find.text('Profile and account'), findsOneWidget);

    await tester.tap(find.text('Join a house'));
    await tester.pumpAndSettle();
    await typeCode(tester, 'pq7rs');
    expect(find.text('Join Pine House'), findsNothing);

    await typeCode(tester, 'pq7rst');
    expect(find.text('Pine House'), findsOneWidget);
    expect(find.text('2 people · Sam and Priya'), findsOneWidget);

    await tester.tap(find.text('Join Pine House'));
    await tester.pumpAndSettle();

    final house = await db.collection('houses').doc('PQ7RST').get();
    expect(house.data()!['members'], ['demo-sam', 'demo-priya', me]);
    expect(container.read(currentHouseIdProvider), 'PQ7RST');
    expect(find.text('today screen'), findsOneWidget);
    expect(find.text('Welcome to Pine House'), findsOneWidget);
  });

  testWidgets('join: a pasted invite link fills the code', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Join a house'));
    await tester.pumpAndSettle();

    await typeCode(tester, 'https://house-backend.web.app/join/pq7rst');
    expect(find.text('Join Pine House'), findsOneWidget);
  });

  testWidgets('join: unknown code and a house you are already in', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Join a house'));
    await tester.pumpAndSettle();

    await typeCode(tester, 'ZZZZZZ');
    expect(
      find.text('No house has that code. Check it with your housemate.'),
      findsOneWidget,
    );

    await typeCode(tester, 'K7Q2XM');
    expect(find.text("You're already in The Lighthouse."), findsOneWidget);
    expect(find.text('Open The Lighthouse'), findsOneWidget);
  });

  testWidgets('an invite link opens straight on Join', (tester) async {
    await pump(tester, at: '/start?code=PQ7RST');
    expect(find.text('Join a house'), findsOneWidget);
    expect(find.text('Join Pine House'), findsOneWidget);
  });

  testWidgets('start: makes the house and the picked starter chores', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Start a new house'));
    await tester.pumpAndSettle();
    expect(find.text("Ava's place"), findsOneWidget, reason: 'suggested name');

    await tester.tap(find.text('Just me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Do the dishes'));
    await tester.pumpAndSettle();
    final button = find.textContaining('Start house with');
    final label = (tester.widget<Text>(button)).data!;
    final count = int.parse(RegExp(r'\d+').firstMatch(label)![0]!);

    await tester.tap(button);
    await tester.pumpAndSettle();

    final houses = await db
        .collection('houses')
        .where('houseName', isEqualTo: "Ava's place")
        .get();
    expect(houses.docs, hasLength(1));
    final id = houses.docs.single.id;
    expect(houses.docs.single['members'], [me]);
    final chores = await db
        .collection('chores')
        .where('houseId', isEqualTo: id)
        .get();
    expect(chores.docs, hasLength(count));
    expect(
      chores.docs.map((d) => d['title']),
      isNot(contains('Do the dishes')),
    );
    expect(
      chores.docs.every((d) => (d['assignedToIds'] as List).single == me),
      isTrue,
    );

    expect(find.text("Ava's place is ready"), findsOneWidget);
    expect(find.text(id), findsOneWidget);
    expect(container.read(currentHouseIdProvider), id);
    await tester.tap(find.text('Go to Today'));
    await tester.pumpAndSettle();
    expect(find.text('today screen'), findsOneWidget);
  });
}
