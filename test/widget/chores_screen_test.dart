import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/models/user_profile.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/house_members_provider.dart';
import 'package:flutter_app/core/providers/houses_provider.dart';
import 'package:flutter_app/core/providers/user_provider.dart';
import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/chores/providers/chores_provider.dart';
import 'package:flutter_app/features/chores/screens/add_edit_chore_screen.dart';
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
            UserProfile(id: 'me', email: 'me@x.co', displayName: 'Ava'),
            UserProfile(id: 'other', email: 'o@x.co', displayName: 'Sam'),
          ],
        ),
      ],
      child: const MaterialApp(home: ChoresScreen()),
    );
  }

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(buildScreen([]));
    await tester.pumpAndSettle();

    expect(find.text('All chores'), findsOneWidget);
    expect(find.text('All done'), findsOneWidget);
    expect(
      find.text('No chores yet. Tap + to add the first one.'),
      findsOneWidget,
    );
  });

  testWidgets('splits active and completed chores', (tester) async {
    final chores = [
      Chore(
        id: '1',
        houseId: 'h',
        title: 'Clean Kitchen',
        assignedToIds: const ['me'],
        dueDate: _day(1),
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

    expect(find.text('To do'), findsOneWidget);
    expect(find.text('Clean Kitchen'), findsOneWidget);
    expect(find.text('Tomorrow · You'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Mow Lawn'), findsOneWidget);
    expect(find.textContaining('Done by Sam'), findsOneWidget);
  });

  testWidgets('tapping a chore opens its sheet', (tester) async {
    await tester.pumpWidget(
      buildScreen([
        Chore(
          id: '1',
          houseId: 'h',
          title: 'Clean Kitchen',
          assignedToIds: const ['me'],
          dueDate: _day(0),
          repeatSchedule: RepeatSchedule.weekly,
          points: 25,
        ),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clean Kitchen'));
    await tester.pumpAndSettle();

    expect(find.text('Done · +25'), findsOneWidget);
    expect(find.text('Today · Weekly · Yours'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Pick a date…'), findsOneWidget);
    // No Pass or Skip without owning one.
    expect(find.text('Use a Pass'), findsNothing);
    expect(find.text('Use a Skip'), findsNothing);
  });

  testWidgets('add chore screen offers an assignee picker', (tester) async {
    await tester.pumpWidget(buildScreen([]));
    await tester.pumpAndSettle();

    // The + button opens this screen; push it the same way.
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute(builder: (_) => const AddEditChoreScreen()));
    await tester.pumpAndSettle();

    expect(find.text('New chore'), findsOneWidget);
    expect(find.text('Worth'), findsOneWidget);
    expect(find.text('Assigned to'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Ava'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Sam'), findsOneWidget);
    final ava = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Ava'),
    );
    expect(ava.selected, isTrue, reason: 'creator is assigned by default');
  });
}

class FixedHouseIdNotifier extends CurrentHouseIdNotifier {
  @override
  String? build() => 'h';
}

/// Midnight, [offset] days from today: a date-only due date like the app saves.
DateTime _day(int offset) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + offset);
}
