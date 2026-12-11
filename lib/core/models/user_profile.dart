import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String id;
  final String email;
  final String? displayName;
  final String? photoURL;
  final String? scheduleDescription;

  /// Points you can spend on Rewards. Stored as `doubloons`, an older name
  /// kept so existing accounts don't need migrating.
  final int doubloons;
  final int lifetimePoints;
  final Map<String, int> inventory;

  /// While set and in the future, you're on time off: your chores are open
  /// to the house and your reminders stop. It's the start of the day you're
  /// back.
  final DateTime? awayUntil;

  UserProfile({
    required this.id,
    required this.email,
    this.displayName,
    this.photoURL,
    this.scheduleDescription,
    this.doubloons = 0,
    this.lifetimePoints = 0,
    this.inventory = const {},
    this.awayUntil,
  });

  bool isAwayAt(DateTime now) => awayUntil != null && now.isBefore(awayUntil!);

  factory UserProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserProfile(
      id: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? data['name'],
      photoURL: data['photoURL'],
      scheduleDescription: data['scheduleDescription'],
      doubloons: data['doubloons'] ?? 0,
      lifetimePoints: data['lifetimePoints'] ?? 0,
      inventory: Map<String, int>.from(data['inventory'] ?? {}),
      awayUntil: (data['awayUntil'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'photoURL': photoURL,
      'scheduleDescription': scheduleDescription,
      'doubloons': doubloons,
      'lifetimePoints': lifetimePoints,
      'inventory': inventory,
      if (awayUntil != null) 'awayUntil': Timestamp.fromDate(awayUntil!),
    };
  }
}
