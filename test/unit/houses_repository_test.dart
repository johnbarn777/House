import 'dart:math';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_app/core/services/houses_repository.dart';
import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/chores/repositories/chores_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;

  setUp(() => db = FakeFirebaseFirestore());

  group('createHouse', () {
    test('makes a house with you as the only member', () async {
      final repo = HousesRepository(firestore: db, random: Random(1));
      final house = await repo.createHouse(name: 'Maple St', userId: 'me');

      expect(house.id, hasLength(houseCodeLength));
      expect(
        house.id.split('').every(houseCodeAlphabet.contains),
        isTrue,
        reason: 'no 0, O, 1 or I',
      );
      final doc = await db.collection('houses').doc(house.id).get();
      expect(doc.data()!['houseName'], 'Maple St');
      expect(doc.data()!['members'], ['me']);
    });

    test('skips a code that is already taken', () async {
      final taken = HousesRepository(
        random: Random(7),
        firestore: db,
      ).newHouseCode();
      await db.collection('houses').doc(taken).set({
        'houseName': 'Old',
        'members': ['sam'],
      });

      final house = await HousesRepository(
        firestore: db,
        random: Random(7),
      ).createHouse(name: 'New', userId: 'me');

      expect(house.id, isNot(taken));
      final old = await db.collection('houses').doc(taken).get();
      expect(old.data()!['houseName'], 'Old');
    });
  });

  group('joinHouse', () {
    late HousesRepository repo;

    setUp(() async {
      repo = HousesRepository(firestore: db);
      await db.collection('houses').doc('ABC234').set({
        'houseName': 'Maple St',
        'members': ['sam'],
      });
    });

    test('adds you to the members', () async {
      final house = await repo.joinHouse('ABC234', 'me');

      expect(house.members, ['sam', 'me']);
      final doc = await db.collection('houses').doc('ABC234').get();
      expect(doc.data()!['members'], ['sam', 'me']);
    });

    test('joining twice changes nothing', () async {
      await repo.joinHouse('ABC234', 'me');
      final again = await repo.joinHouse('ABC234', 'me');

      expect(again.members, ['sam', 'me']);
    });

    test('an unknown code throws HouseNotFound', () async {
      expect(
        () => repo.joinHouse('ZZZZZZ', 'me'),
        throwsA(isA<HouseNotFound>()),
      );
    });
  });

  test('addChores writes every chore', () async {
    await ChoresRepository(db).addChores([
      const Chore(id: '', houseId: 'h', title: 'Dishes'),
      const Chore(id: '', houseId: 'h', title: 'Trash'),
    ]);

    final saved = await db.collection('chores').get();
    expect(
      saved.docs.map((d) => d['title']),
      unorderedEquals(['Dishes', 'Trash']),
    );
  });
}
