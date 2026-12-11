import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/firebase_providers.dart';
import 'package:flutter_app/core/providers/houses_provider.dart';
import 'package:flutter_app/core/theme/app_theme.dart';
import 'package:flutter_app/features/add/add_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../demo/main.dart';

class _Lighthouse extends CurrentHouseIdNotifier {
  @override
  String? build() => 'K7Q2XM';
}

/// The + sheet against the demo house in an in-memory Firestore, so each
/// test checks what actually gets written.
void main() {
  late FakeFirebaseFirestore db;
  final me = DemoUser().uid;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await seedDemoHouse(db, DateTime.now());
  });

  Future<void> open(WidgetTester tester) async {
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
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showAddSheet(context, ref),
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

  Future<List<Map<String, dynamic>>> docs(
    Query<Map<String, dynamic>> q,
  ) async => (await q.get()).docs.map((d) => d.data()).toList();

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const ValueKey('add-text')), text);
    await tester.pumpAndSettle();
  }

  testWidgets('adds a chore for you, due today', (tester) async {
    await open(tester);
    expect(find.text('Who'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    await type(tester, 'Fix the gate');
    await tester.tap(find.text('Add chore'));
    await tester.pumpAndSettle();

    final saved = await docs(
      db.collection('chores').where('title', isEqualTo: 'Fix the gate'),
    );
    expect(saved, hasLength(1));
    expect(saved.single['assignedToIds'], [me]);
    expect(saved.single['houseId'], 'K7Q2XM');
    expect(find.text('Added Fix the gate'), findsOneWidget);
    expect(find.text('Add chore'), findsNothing, reason: 'sheet closed');
  });

  testWidgets('ideas fill the field and go away once there is text', (
    tester,
  ) async {
    await open(tester);
    expect(find.widgetWithText(ActionChip, 'Vacuum'), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, 'Vacuum'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Vacuum'), findsOneWidget);
    expect(find.byType(ActionChip), findsNothing);
  });

  testWidgets('Who menu can leave a chore for anyone', (tester) async {
    await open(tester);
    await type(tester, 'Wash the car');
    await tester.tap(find.text('Who'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anyone').last);
    await tester.pumpAndSettle();
    expect(find.text('Anyone'), findsOneWidget);

    await tester.tap(find.text('Add chore'));
    await tester.pumpAndSettle();
    final saved = await docs(
      db.collection('chores').where('title', isEqualTo: 'Wash the car'),
    );
    expect(saved.single['assignedToIds'], isEmpty);
  });

  testWidgets('a new fridge item goes on the shopping list', (tester) async {
    await open(tester);
    await tester.tap(find.text('Fridge'));
    await tester.pumpAndSettle();
    await type(tester, 'Bread');
    await tester.tap(find.text('Add to the list'));
    await tester.pumpAndSettle();

    final items = db.collection('houses/K7Q2XM/fridge_items');
    final bread = await docs(items.where('name', isEqualTo: 'Bread'));
    expect(bread.single['isOnShoppingList'], isTrue);
    expect(find.text('Added Bread to the list'), findsOneWidget);
  });

  testWidgets('an item you already have goes back on the list, not twice', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Fridge'));
    await tester.pumpAndSettle();
    await type(tester, 'eggs');
    expect(
      find.text('Eggs is already in the fridge. This puts it on the list.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Add to the list'));
    await tester.pumpAndSettle();
    final items = db.collection('houses/K7Q2XM/fridge_items');
    final eggs = await docs(items.where('name', isEqualTo: 'Eggs'));
    expect(eggs, hasLength(1));
    expect(eggs.single['isOnShoppingList'], isTrue);
    expect(await docs(items.where('name', isEqualTo: 'eggs')), isEmpty);
  });

  testWidgets('a note splits its first line into the title', (tester) async {
    await open(tester);
    await tester.tap(find.text('Note'));
    await tester.pumpAndSettle();
    await type(tester, 'Bin day\nBins go out Tuesday night.');
    await tester.tap(find.text('Post note'));
    await tester.pumpAndSettle();

    final notes = await docs(
      db.collection('house_notes').where('title', isEqualTo: 'Bin day'),
    );
    expect(notes.single['content'], 'Bins go out Tuesday night.');
    expect(notes.single['creatorId'], me);
    expect(find.text('Posted'), findsOneWidget);
  });
}
