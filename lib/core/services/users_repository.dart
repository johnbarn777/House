import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../providers/firebase_providers.dart';

class UsersRepository {
  final FirebaseFirestore _firestore;

  UsersRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<UserProfile?> getUserProfile(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (!doc.exists) return null;
    return UserProfile.fromFirestore(doc);
  }

  Stream<UserProfile?> getUserStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserProfile.fromFirestore(doc);
    });
  }

  Future<List<UserProfile>> getUsers(List<String> userIds) async {
    if (userIds.isEmpty) return [];
    final profiles = await Future.wait(
      userIds.map((id) async {
        try {
          return await getUserProfile(id);
        } catch (_) {
          return null;
        }
      }),
    );
    return profiles.whereType<UserProfile>().toList();
  }

  /// Creates the profile document on first sign-in so gamification and
  /// housemates' names work for every account, not only ones that edited a profile.
  /// Housemates can read this document, so it holds no email address.
  Future<void> ensureUserProfile(User user) async {
    final ref = _firestore.collection('users').doc(user.uid);
    final doc = await ref.get();
    if (doc.exists) {
      final data = doc.data() ?? {};
      final missing = <String, dynamic>{
        if (data.containsKey('email')) 'email': FieldValue.delete(),
        if (data.containsKey('phone')) 'phone': FieldValue.delete(),
        if (data['displayName'] == null)
          'displayName': data['name'] ?? _fallbackName(user),
        if (data['doubloons'] == null) 'doubloons': 0,
        if (data['lifetimePoints'] == null) 'lifetimePoints': 0,
      };
      if (missing.isNotEmpty) await ref.update(missing);
      return;
    }
    await ref.set({
      'displayName': _fallbackName(user),
      'photoURL': user.photoURL,
      'doubloons': 0,
      'lifetimePoints': 0,
      'inventory': <String, int>{},
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  String _fallbackName(User user) {
    final name = user.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = user.email;
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'Housemate';
  }

  /// Starts time off until [until] (the day you're back), or ends it when
  /// [until] is null.
  Future<void> setAwayUntil(String userId, DateTime? until) {
    return _firestore.collection('users').doc(userId).update({
      'awayUntil': until == null
          ? FieldValue.delete()
          : Timestamp.fromDate(until),
    });
  }

  Future<void> updateScheduleDescription(
    String userId,
    String description,
  ) async {
    await _firestore.collection('users').doc(userId).update({
      'scheduleDescription': description,
    });
  }
}

final usersRepositoryProvider = Provider<UsersRepository>((ref) {
  return UsersRepository(firestore: ref.watch(firestoreProvider));
});
