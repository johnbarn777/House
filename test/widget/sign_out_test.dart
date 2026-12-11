import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_app/core/services/auth_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/firebase_providers.dart';
import 'package:flutter_app/core/services/notification_service.dart';
import 'package:flutter_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

import '../../demo/main.dart';
import 'navigation_test.mocks.dart';

/// Signing out of a house with chores goes back to sign-in cleanly. The
/// router once refreshed mid-notification here and crashed with "Tried to
/// rebuild the chores provider multiple times in the same frame".
void main() {
  testWidgets('signing out returns to sign-in without errors', (tester) async {
    final db = FakeFirebaseFirestore();
    await seedDemoHouse(db, DateTime.now());
    final changes = StreamController<User?>.broadcast();
    final auth = MockAuthRepository();
    when(auth.authStateChanges).thenAnswer((_) async* {
      yield DemoUser();
      yield* changes.stream;
    });
    when(auth.currentAuthMethod).thenReturn(AuthMethod.password);
    final notes = MockNotificationService();
    when(notes.initialize()).thenAnswer((_) async {});
    when(notes.onNotificationTap).thenAnswer((_) => const Stream.empty());
    when(notes.requestPermissions()).thenAnswer((_) async {});
    when(notes.syncChoreReminders(any, any)).thenAnswer((_) async {});
    when(notes.cancelAll()).thenAnswer((_) async {});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          authRepositoryProvider.overrideWithValue(auth),
          notificationServiceProvider.overrideWithValue(notes),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Good'), findsOneWidget);
    changes.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Use email instead'), findsOneWidget);
  });
}
