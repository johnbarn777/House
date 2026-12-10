import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/house.dart';

/// No house has the code someone typed.
class HouseNotFound implements Exception {
  const HouseNotFound(this.code);

  final String code;

  @override
  String toString() => 'HouseNotFound($code)';
}

/// Letters and digits for new house codes. Leaves out 0/O and 1/I, which
/// people mix up when reading a code aloud. Joining still accepts any code.
const houseCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const houseCodeLength = 6;

class HousesRepository {
  final FirebaseFirestore _firestore;
  final Random _random;

  HousesRepository({FirebaseFirestore? firestore, Random? random})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _random = random ?? Random.secure();

  CollectionReference<Map<String, dynamic>> get _houses =>
      _firestore.collection('houses');

  Stream<List<House>> getHousesForUser(String userId) {
    return _houses
        .where('members', arrayContains: userId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => House.fromFirestore(doc)).toList(),
        );
  }

  Future<House?> getHouse(String houseId) async {
    final doc = await _houses.doc(houseId).get();
    if (!doc.exists) return null;
    return House.fromFirestore(doc);
  }

  String newHouseCode() => String.fromCharCodes(
    Iterable.generate(
      houseCodeLength,
      (_) => houseCodeAlphabet.codeUnitAt(
        _random.nextInt(houseCodeAlphabet.length),
      ),
    ),
  );

  /// Creates a house with [userId] as its only member. The document id is
  /// the house code.
  Future<House> createHouse({
    required String name,
    required String userId,
  }) async {
    for (var attempt = 0; attempt < 8; attempt++) {
      final code = newHouseCode();
      final ref = _houses.doc(code);
      if ((await ref.get()).exists) continue;
      await ref.set({
        'houseName': name,
        'members': [userId],
        'createdAt': FieldValue.serverTimestamp(),
      });
      return House(id: code, houseName: name, members: [userId]);
    }
    throw StateError('Could not find a free house code.');
  }

  /// Adds [userId] to the house with [code]. Joining a house you're already
  /// in changes nothing. Throws [HouseNotFound] for an unknown code.
  Future<House> joinHouse(String code, String userId) async {
    final ref = _houses.doc(code);
    final doc = await ref.get();
    if (!doc.exists) throw HouseNotFound(code);
    final house = House.fromFirestore(doc);
    if (house.members.contains(userId)) return house;
    await ref.update({
      'members': FieldValue.arrayUnion([userId]),
    });
    return House(
      id: house.id,
      houseName: house.houseName,
      members: [...house.members, userId],
    );
  }
}
