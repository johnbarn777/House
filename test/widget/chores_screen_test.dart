import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/models/user_profile.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/house_members_provider.dart';
import 'package:flutter_app/core/providers/houses_provider.dart';
import 'package:flutter_app/core/providers/user_provider.dart';
import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/chores/providers/chores_provider.dart';
import 'package:flutter_app/features/chores/screens/chores_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'chores_screen_test.mocks.dart';

@GenerateMocks([User])
void main() {
  late MockUser mockUser;

  setUp(() {
    mockUser = MockUser();
    when(mockUser.uid).thenReturn('me');
  });

  Widget buildScreen(List<Chore> chores) {
    return ProviderScope(
      overrides: [
        choresProvider.overrideWith((ref) => Stream.value(chores)),
        authStateProvider.overrideWith((ref) => Stream.value(mockUser)),
        currentUserProvider.overrideWith((ref) => Stream.value(null)),
        currentHouseIdProvider.overrideWith(() => FixedHouseIdNotifier()),
        houseMembersProvider.overrideWith(
          (ref) async => [
            UserProfile(id: 'me', email: 'me@x.co', displayName: 'Anne'),
            UserProfile(id: 'other', email: 'o@x.co', displayName: 'Jack'),
          ],
        ),
      ],
      child: const MaterialApp(home: ChoresScreen()),
    );
  }

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(buildScreen([]));
    await tester.pumpAndSettle();

    expect(find.text('SHIPSHAPE'), findsOneWidget);
    expect(find.text('No pending duties.'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('splits active and completed chores', (tester) async {
    final chores = [
      Chore(
        id: '1',
        houseId: 'h',
        title: 'Clean Kitchen',
        assignedToIds: const ['me'],
        dueDate: DateTime.now().add(const Duration(days: 1)),
      ),
      Chore(
        id: '2',
        houseId: 'h',
        title: 'Mow Lawn',
        isCompleted: true,
        completedBy: 'other',
        dueDate: DateTime.now(),
      ),
    ];
    await tester.pumpWidget(buildScreen(chores));
    await tester.pumpAndSettle();

    expect(find.text('ACTIVE ORDERS'), findsOneWidget);
    expect(find.text('Clean Kitchen'), findsOneWidget);
    expect(find.text('COMPLETED LOGS'), findsOneWidget);
    expect(find.text('Mow Lawn'), findsOneWidget);
    // Assignee badge shows the member's initial.
    expect(find.text('A'), findsOneWidget);
  });

  testWidgets('FAB opens the add chore screen with crew picker', (
    tester,
  ) async {
    await tester.pumpWidget(buildScreen([]));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Add Chore'), findsOneWidget);
    expect(find.text('Assigned crew'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Anne'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Jack'), findsOneWidget);
    final anne = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Anne'),
    );
    expect(anne.selected, isTrue, reason: 'creator is assigned by default');
  });
}

class FixedHouseIdNotifier extends CurrentHouseIdNotifier {
  @override
  String? build() => 'h';
}
