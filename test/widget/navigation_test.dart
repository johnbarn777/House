import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/models/house.dart';
import 'package:flutter_app/core/models/user_profile.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/house_members_provider.dart';
import 'package:flutter_app/core/providers/houses_provider.dart';
import 'package:flutter_app/core/providers/user_provider.dart';
import 'package:flutter_app/core/services/auth_repository.dart';
import 'package:flutter_app/core/services/houses_repository.dart';
import 'package:flutter_app/core/services/notification_service.dart';
import 'package:flutter_app/core/services/users_repository.dart';
import 'package:flutter_app/features/chores/providers/chores_provider.dart';
import 'package:flutter_app/features/fridge/providers/fridge_provider.dart';
import 'package:flutter_app/features/house_notes/providers/house_notes_provider.dart';
import 'package:flutter_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'navigation_test.mocks.dart';

@GenerateMocks([
  User,
  HousesRepository,
  AuthRepository,
  NotificationService,
  UsersRepository,
])
void main() {
  late MockUser mockUser;
  late MockHousesRepository mockHousesRepository;
  late MockAuthRepository mockAuthRepository;
  late MockNotificationService mockNotificationService;
  late MockUsersRepository mockUsersRepository;

  final house = House(
    id: 'ABC123',
    houseName: 'Test House',
    members: const ['me'],
  );
  final profile = UserProfile(
    id: 'me',
    email: 'me@x.co',
    displayName: 'Ava Stone',
    doubloons: 42,
  );

  setUp(() {
    mockUser = MockUser();
    mockHousesRepository = MockHousesRepository();
    mockAuthRepository = MockAuthRepository();
    mockNotificationService = MockNotificationService();
    mockUsersRepository = MockUsersRepository();

    when(mockUser.uid).thenReturn('me');
    when(mockUser.email).thenReturn('ava@example.com');
    when(mockUser.displayName).thenReturn('Ava Stone');
    when(mockUser.photoURL).thenReturn(null);
    when(
      mockAuthRepository.authStateChanges,
    ).thenAnswer((_) => Stream.value(mockUser));
    when(mockAuthRepository.currentUser).thenReturn(mockUser);
    when(mockAuthRepository.currentAuthMethod).thenReturn(AuthMethod.password);
    when(
      mockHousesRepository.getHousesForUser('me'),
    ).thenAnswer((_) => Stream.value([house]));
    when(mockNotificationService.initialize()).thenAnswer((_) async {});
    when(
      mockNotificationService.onNotificationTap,
    ).thenAnswer((_) => const Stream.empty());
    when(mockNotificationService.requestPermissions()).thenAnswer((_) async {});
    when(
      mockNotificationService.syncChoreReminders(any, any),
    ).thenAnswer((_) async {});
    when(mockNotificationService.cancelAll()).thenAnswer((_) async {});
    when(mockUsersRepository.ensureUserProfile(any)).thenAnswer((_) async {});
  });

  testWidgets('signed-in user can move between Today, House and Settings', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(mockUser)),
          authRepositoryProvider.overrideWithValue(mockAuthRepository),
          housesRepositoryProvider.overrideWithValue(mockHousesRepository),
          notificationServiceProvider.overrideWithValue(
            mockNotificationService,
          ),
          usersRepositoryProvider.overrideWithValue(mockUsersRepository),
          currentUserProvider.overrideWith((ref) => Stream.value(profile)),
          houseMembersProvider.overrideWith((ref) async => [profile]),
          choresProvider.overrideWith((ref) => Stream.value([])),
          houseNotesProvider.overrideWith((ref) => Stream.value([])),
          fridgeItemsProvider.overrideWith((ref) => Stream.value([])),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Today tab is the start screen.
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('All done.'), findsOneWidget);
    expect(find.text('Good ${_greeting()}, Ava'), findsOneWidget);
    verify(mockUsersRepository.ensureUserProfile(mockUser)).called(1);
    verify(mockNotificationService.requestPermissions()).called(1);

    // House tab: name, code, people.
    await tester.tap(find.text('House'));
    await tester.pumpAndSettle();
    expect(find.text('Test House'), findsOneWidget);
    expect(find.textContaining('CODE ABC123'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ava Stone'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ava Stone'), findsOneWidget);

    // Settings opens from House as a pushed page.
    await tester.scrollUntilVisible(
      find.text('Profile and account'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile and account'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Delete account'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Reset password'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);
  });

  testWidgets('a signed-in user with no house lands on Start', (tester) async {
    when(
      mockHousesRepository.getHousesForUser('me'),
    ).thenAnswer((_) => Stream.value([]));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(mockUser)),
          authRepositoryProvider.overrideWithValue(mockAuthRepository),
          housesRepositoryProvider.overrideWithValue(mockHousesRepository),
          notificationServiceProvider.overrideWithValue(
            mockNotificationService,
          ),
          usersRepositoryProvider.overrideWithValue(mockUsersRepository),
          currentUserProvider.overrideWith((ref) => Stream.value(profile)),
          choresProvider.overrideWith((ref) => Stream.value([])),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Set up your house'), findsOneWidget);
    expect(find.text('Join a house'), findsOneWidget);
    expect(find.text('Start a new house'), findsOneWidget);
  });
}

String _greeting() {
  final h = DateTime.now().hour;
  return h < 12 ? 'morning' : (h < 17 ? 'afternoon' : 'evening');
}
