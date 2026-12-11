// Demo mode: runs House signed in as a sample user, on an in-memory
// database filled with a sample house. Nothing is read from or written to
// the real Firebase project, and nothing survives a restart.
//
// Debug builds only. This file lives outside lib/, so release builds of
// lib/main.dart never contain it. See docs/DEMO_MODE.md for how to run it.
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/firebase_providers.dart';
import 'package:flutter_app/core/services/auth_repository.dart';
import 'package:flutter_app/core/services/house_memory.dart';
import 'package:flutter_app/firebase_options.dart';
import 'package:flutter_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _me = 'demo-ava';
const _sam = 'demo-sam';
const _priya = 'demo-priya';
const _leo = 'demo-leo';
const _houseId = 'K7Q2XM';

Future<void> main() async {
  if (kReleaseMode) {
    throw StateError('Demo mode runs in debug builds only.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  // Still needed: a few services touch Firebase Auth or Storage on startup.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final db = FakeFirebaseFirestore();
  await seedDemoHouse(db, DateTime.now());
  final houseMemory = await HouseMemory.load();

  runApp(
    ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
        houseMemoryProvider.overrideWithValue(houseMemory),
      ],
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: Banner(
          message: 'DEMO',
          location: BannerLocation.bottomStart,
          child: MyApp(),
        ),
      ),
    ),
  );
}

/// Always signed in as Ava. Signing out shows the sign-in screen; signing in
/// there with anything (no password is checked) comes straight back.
class DemoAuthRepository extends AuthRepository {
  DemoAuthRepository();

  final _changes = StreamController<User?>.broadcast();
  User? _user = DemoUser();

  void _set(User? user) {
    _user = user;
    _changes.add(user);
  }

  @override
  Stream<User?> get authStateChanges async* {
    yield _user;
    yield* _changes.stream;
  }

  @override
  User? get currentUser => _user;

  @override
  AuthMethod get currentAuthMethod => AuthMethod.password;

  Future<User?> _signIn() async {
    _set(DemoUser());
    return _user;
  }

  @override
  Future<User?> signInWithEmailAndPassword(String email, String password) =>
      _signIn();

  @override
  Future<User?> createUserWithEmailAndPassword(String email, String password) =>
      _signIn();

  @override
  Future<User?> signInWithGoogle() => _signIn();

  @override
  Future<User?> signInWithApple() => _signIn();

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<bool> reauthenticateForDeletion({String? password}) async => false;

  @override
  Future<void> deleteCurrentUser() async {}

  @override
  Future<void> signOut() async => _set(null);
}

/// The sample user. Only the fields House reads are filled in.
class DemoUser implements User {
  @override
  String get uid => _me;

  @override
  String? get email => 'ava@demo.house';

  @override
  String? get displayName => 'Ava Stone';

  @override
  String? get photoURL => null;

  @override
  bool get isAnonymous => false;

  @override
  bool get emailVerified => true;

  @override
  List<UserInfo> get providerData => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fills [db] with "The Lighthouse": four people, a week of chores relative
/// to [now] (one overdue, some due today, some done by others), notes and a
/// shopping list. Also a second house, so the house switcher shows.
Future<void> seedDemoHouse(FakeFirebaseFirestore db, DateTime now) async {
  final today = DateTime(now.year, now.month, now.day);
  DateTime day(int offset) => today.add(Duration(days: offset));
  Timestamp ts(DateTime t) => Timestamp.fromDate(t);

  Future<void> user(String id, String name, int points, [Map? inventory]) =>
      db.collection('users').doc(id).set({
        'displayName': name,
        'doubloons': points,
        'lifetimePoints': points + 200,
        'inventory': inventory ?? {},
      });
  await user(_me, 'Ava Stone', 340, {'veto_card': 1, 'skip_pass': 1});
  await user(_sam, 'Sam', 410);
  await user(_priya, 'Priya', 285);
  await user(_leo, 'Leo', 120);
  // Leo is on time off, so his chores are open to the house.
  await db.collection('users').doc(_leo).update({'awayUntil': ts(day(3))});

  await db.collection('houses').doc(_houseId).set({
    'houseName': 'The Lighthouse',
    'members': [_me, _sam, _priya, _leo],
  });
  await db.collection('houses').doc('M0MS01').set({
    'houseName': "Mum's place",
    'members': [_me],
  });

  Future<void> chore(
    String title, {
    DateTime? due,
    List<String> to = const [_me],
    String repeat = 'none',
    int points = 10,
    String? doneBy,
    DateTime? doneAt,
    String description = '',
  }) => db.collection('chores').add({
    'houseId': _houseId,
    'title': title,
    'description': description,
    'assignedToIds': to,
    'dueDate': due == null ? null : ts(due),
    'isCompleted': doneBy != null,
    'completedBy': doneBy,
    'completedAt': doneAt == null ? null : ts(doneAt),
    'repeatSchedule': repeat,
    'snoozeHistory': [],
    'points': points,
  });

  // Yours.
  await chore(
    'Take out the trash',
    due: day(-1),
    repeat: 'weekly',
    points: 20,
    description: 'Bins go out before 7 AM.',
  );
  await chore('Wipe kitchen counters', due: day(0), repeat: 'daily');
  await chore('Water the plants', due: day(0), points: 10);
  await chore(
    'Unload the dishwasher',
    due: day(0),
    doneBy: _me,
    doneAt: now.subtract(const Duration(hours: 1)),
    points: 5,
  );
  await chore('Vacuum living room', due: day(2), repeat: 'weekly', points: 25);
  await chore('Change bed sheets', due: day(4), points: 15);
  await chore('Descale the kettle', to: const [], points: 15);

  // Everyone else's.
  await chore(
    'Clean the bathroom',
    due: day(0),
    to: const [_sam],
    points: 40,
    doneBy: _sam,
    doneAt: now.subtract(const Duration(hours: 2)),
  );
  await chore('Mop the kitchen', due: day(-2), to: const [_leo], points: 25);
  await chore(
    'Buy groceries',
    due: day(0),
    to: const [_priya],
    points: 15,
    doneBy: _priya,
    doneAt: now.subtract(const Duration(hours: 5)),
  );
  await chore('Vacuum the stairs', due: day(1), to: const [_priya], points: 15);

  Future<void> note(
    String by,
    String title,
    String content, {
    bool pinned = false,
    String urgency = 'info',
    required Duration ago,
  }) => db.collection('house_notes').add({
    'houseId': _houseId,
    'creatorId': by,
    'title': title,
    'content': content,
    'urgency': urgency,
    'isPinned': pinned,
    'createdAt': now.subtract(ago).toIso8601String(),
  });
  await note(
    _priya,
    'Landlord visiting Friday, 10 AM',
    'Hallway needs to be clear.',
    pinned: true,
    urgency: 'important',
    ago: const Duration(days: 1),
  );
  await note(
    _sam,
    'Recycling day changed',
    'Recycling goes out on Wednesdays now.',
    ago: const Duration(days: 2),
  );
  await note(
    _leo,
    'Spare key',
    'Spare key is with Leo until Sunday.',
    ago: const Duration(hours: 3),
  );

  Future<void> fridge(
    String name,
    String category, {
    bool toBuy = false,
    String status = 'inStock',
    DateTime? expires,
  }) => db.collection('houses').doc(_houseId).collection('fridge_items').add({
    'name': name,
    'category': category,
    'quantity': 1.0,
    'unit': 'units',
    'status': status,
    'isOnShoppingList': toBuy,
    'expirationDate': expires == null ? null : ts(expires),
    'location': 'fridge',
    'houseId': _houseId,
    'lastPurchased': null,
    'typicalLifespanDays': null,
    'autoRestock': false,
  });
  await fridge('Milk', 'dairy', toBuy: true, status: 'outOfStock');
  await fridge('Trash bags', 'household', toBuy: true, status: 'low');
  await fridge('Dish soap', 'household', toBuy: true, status: 'low');
  await fridge('Eggs', 'dairy', expires: day(3));
  await fridge('Spinach', 'produce', expires: day(1));
  await fridge('Coffee', 'pantry');
}
