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
    displayName: 'Anne Bonny',
    doubloons: 42,
  );

  setUp(() {
    mockUser = MockUser();
    mockHousesRepository = MockHousesRepository();
    mockAuthRepository = MockAuthRepository();
    mockNotificationService = MockNotificationService();
    mockUsersRepository = MockUsersRepository();

    when(mockUser.uid).thenReturn('me');
    when(
      mockAuthRepository.authStateChanges,
    ).thenAnswer((_) => Stream.value(mockUser));
    when(mockAuthRepository.currentUser).thenReturn(mockUser);
    when(
      mockAuthRepository.currentAuthMethod,
    ).thenReturn(AuthMethod.password);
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

  testWidgets('signed-in user can move between all tabs', (tester) async {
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

    // Deck (house) tab
    expect(find.text("CAPTAIN'S LOG"), findsOneWidget);
    expect(
      find.textContaining('ABC123', findRichText: true),
      findsOneWidget,
      reason: 'house code shown',
    );
    await tester.scrollUntilVisible(
      find.text('THE CREW'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.widgetWithText(Chip, 'Anne Bonny'), findsOneWidget);
    verify(mockUsersRepository.ensureUserProfile(mockUser)).called(1);
    verify(mockNotificationService.requestPermissions()).called(1);

    // Duties (chores) tab
    await tester.tap(find.text('DUTIES'));
    await tester.pumpAndSettle();
    expect(find.text('SHIPSHAPE'), findsOneWidget);

    // Galley (fridge) tab
    await tester.tap(find.text('GALLEY'));
    await tester.pumpAndSettle();
    expect(find.text('SHIPSHAPE'), findsNothing);

    // Helm (settings) tab
    await tester.tap(find.text('HELM'));
    await tester.pumpAndSettle();
    expect(find.text('QUARTERMASTER'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Delete account'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Reset password'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);
  });
}
