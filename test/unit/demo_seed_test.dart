import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_app/core/models/house.dart';
import 'package:flutter_app/core/models/user_profile.dart';
import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/fridge/models/fridge_item.dart';
import 'package:flutter_app/features/house_notes/models/house_note.dart';
import 'package:flutter_app/features/today/today_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../demo/main.dart';

/// Keeps the demo's sample data readable by the app's real models, so demo
/// mode doesn't quietly break when a model changes.
void main() {
  test('demo house seeds data the app can read', () async {
    final db = FakeFirebaseFirestore();
    final now = DateTime(2026, 12, 9, 18);
    await seedDemoHouse(db, now);

    final me = UserProfile.fromFirestore(
      await db.collection('users').doc('demo-ava').get(),
    );
    expect(me.displayName, 'Ava Stone');
    expect(me.inventory['veto_card'], 1);

    final houses =
        (await db
                .collection('houses')
                .where('members', arrayContains: 'demo-ava')
                .get())
            .docs
            .map(House.fromFirestore)
            .toList();
    expect(houses.map((h) => h.houseName), contains('The Lighthouse'));

    final chores = (await db.collection('chores').get()).docs
        .map(Chore.fromFirestore)
        .toList();
    final today = buildToday(chores: chores, uid: 'demo-ava', now: now);
    expect(today.heroKind, HeroKind.overdue);
    expect(today.hero!.title, 'Take out the trash');
    expect(today.doneToday, 1);
    expect(today.thisWeek, isNotEmpty);
    expect(today.anytime, isNotEmpty);
    expect(today.activity, hasLength(2));

    final notes = (await db.collection('house_notes').get()).docs
        .map((d) => HouseNote.fromMap(d.data(), d.id))
        .toList();
    expect(
      buildToday(
        chores: chores,
        uid: 'demo-ava',
        now: now,
        notes: notes,
      ).activity.where((a) => a.note != null),
      hasLength(1),
    );
    expect(notes.where((n) => n.isPinned), hasLength(1));

    final fridge =
        (await db
                .collection('houses')
                .doc('K7Q2XM')
                .collection('fridge_items')
                .get())
            .docs
            .map((DocumentSnapshot d) => FridgeItem.fromFirestore(d))
            .toList();
    expect(fridge.where((f) => f.isOnShoppingList), hasLength(3));
  });
}
