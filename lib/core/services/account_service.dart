import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import 'auth_repository.dart';
import 'notification_service.dart';
import '../providers/firebase_providers.dart';

final accountServiceProvider = Provider<AccountService>((ref) {
  return AccountService(
    firestore: ref.watch(firestoreProvider),
    storage: FirebaseStorage.instance,
    auth: ref.watch(authRepositoryProvider),
    notifications: ref.watch(notificationServiceProvider),
  );
});

/// Permanently deletes a user's account and personal data.
/// Shared house content (chores, notes, fridge items) stays with the house.
class AccountService {
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;
  final AuthRepository auth;
  final NotificationService notifications;

  AccountService({
    required this.firestore,
    required this.storage,
    required this.auth,
    required this.notifications,
  });

  /// Returns false if the user cancelled re-authentication.
  Future<bool> deleteAccount({String? password}) async {
    final user = auth.currentUser;
    if (user == null) return false;
    final uid = user.uid;

    final reauthenticated = await auth.reauthenticateForDeletion(
      password: password,
    );
    if (!reauthenticated) return false;

    final houses = await firestore
        .collection('houses')
        .where('members', arrayContains: uid)
        .get();
    for (final house in houses.docs) {
      await house.reference.update({
        'members': FieldValue.arrayRemove([uid]),
      });
    }

    final transactions = await firestore
        .collection('transaction_history')
        .where('userId', isEqualTo: uid)
        .get();
    for (final tx in transactions.docs) {
      await tx.reference.delete();
    }

    try {
      await storage.ref('profile_images/$uid.jpg').delete();
    } catch (e) {
      debugPrint('No profile image to delete: $e');
    }

    await firestore.collection('users').doc(uid).delete();
    await notifications.cancelAll();
    await auth.deleteCurrentUser();
    return true;
  }
}
