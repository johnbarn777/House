import 'package:flutter/material.dart';
import 'package:flutter_app/core/models/house.dart';
import 'package:flutter_app/core/models/user_profile.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/providers/house_members_provider.dart';
import 'package:flutter_app/core/providers/houses_provider.dart';
import 'package:flutter_app/core/providers/user_provider.dart';
import 'package:flutter_app/core/theme/app_theme.dart';
import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/chores/providers/chores_provider.dart';
import 'package:flutter_app/features/today/today_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

import 'chores_screen_test.mocks.dart';

/// Records what Today asks the controller to do instead of writing to
/// Firestore.
class FakeChoreController extends ChoreController {
  final completed = <String>[];
  final reopened = <String>[];

  @override
  Future<void> completeChore(
    String choreId,
    String userId, {
    String? photoUrl,
    String? note,
  }) async => completed.add(choreId);

  @override
  Future<void> uncompleteChore(String choreId) async => reopened.add(choreId);
}

class FixedHouseIdNotifier extends CurrentHouseIdNotifier {
  @override
  String? build() => 'h';
}

DateTime _day(int offset) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + offset);
}

void main() {
  late MockUser user;
  late FakeChoreController controller;

  setUp(() {
    user = MockUser();
    when(user.uid).thenReturn('me');
    controller = FakeChoreController();
  });

  Widget build(List<Chore> chores, {int points = 0}) {
    final me = UserProfile(
      id: 'me',
      email: 'me@x.co',
      displayName: 'Ava Stone',
      doubloons: points,
    );
    return ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(user)),
        currentUserProvider.overrideWith((ref) => Stream.value(me)),
        currentHouseIdProvider.overrideWith(FixedHouseIdNotifier.new),
        housesProvider.overrideWith(
          (ref) => Stream.value([
            House(id: 'h', houseName: 'The Lighthouse', members: const ['me']),
          ]),
        ),
        houseMembersProvider.overrideWith(
          (ref) async => [
            me,
            UserProfile(id: 'sam', email: 's@x.co', displayName: 'Sam'),
          ],
        ),
        choresProvider.overrideWith((ref) => Stream.value(chores)),
        choreControllerProvider.overrideWith(() => controller),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const TodayScreen()),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
  }

  testWidgets('greets you and shows the overdue chore first', (tester) async {
    await tester.pumpWidget(
      build([
        Chore(
          id: 'a',
          houseId: 'h',
          title: 'Water the plants',
          dueDate: _day(0),
        ),
        Chore(
          id: 'b',
          houseId: 'h',
          title: 'Take out the trash',
          dueDate: _day(-1),
          points: 25,
        ),
        Chore(id: 'c', houseId: 'h', title: 'Vacuum', dueDate: _day(2)),
        Chore(
          id: 'd',
          houseId: 'h',
          title: 'Sams job',
          dueDate: _day(0),
          assignedToIds: const ['sam'],
        ),
      ]),
    );
    await settle(tester);

    expect(find.textContaining(', Ava'), findsOneWidget);
    expect(find.text('The Lighthouse'), findsOneWidget);
    expect(find.text('OVERDUE · DUE YESTERDAY'), findsOneWidget);
    expect(find.text('Take out the trash'), findsOneWidget);
    expect(find.text('Done · +25'), findsOneWidget);
    expect(find.text('Also today'), findsOneWidget);
    expect(find.text('0 of 2 done'), findsOneWidget);
    expect(find.text('Water the plants'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Vacuum'), findsOneWidget);
    expect(find.text('Sams job'), findsNothing);
  });

  testWidgets('Done on the card completes it and offers Undo', (tester) async {
    await tester.pumpWidget(
      build([
        Chore(
          id: 'trash',
          houseId: 'h',
          title: 'Take out the trash',
          dueDate: _day(0),
          points: 20,
        ),
      ]),
    );
    await settle(tester);

    expect(find.text('UP NEXT'), findsOneWidget);
    await tester.tap(find.text('Done · +20'));
    await tester.pump();
    expect(controller.completed, ['trash']);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('+20 · Take out the trash'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(controller.reopened, ['trash']);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('All done when nothing is left, with what comes next', (
    tester,
  ) async {
    await tester.pumpWidget(
      build([
        Chore(
          id: 'done',
          houseId: 'h',
          title: 'Wipe counters',
          isCompleted: true,
          completedBy: 'me',
          completedAt: DateTime.now(),
          points: 15,
        ),
        Chore(
          id: 'next',
          houseId: 'h',
          title: 'Change sheets',
          dueDate: _day(1),
        ),
      ], points: 200),
    );
    await settle(tester);

    expect(find.text('All done.'), findsOneWidget);
    expect(find.textContaining('You earned 15 points today.'), findsOneWidget);
    expect(
      find.textContaining('Next up: Change sheets, Tomorrow.'),
      findsOneWidget,
    );
    expect(find.text('Visit Rewards'), findsOneWidget);
    expect(find.text('1 of 1 done'), findsOneWidget);
  });

  testWidgets('Later opens the chore sheet', (tester) async {
    await tester.pumpWidget(
      build([
        Chore(id: 'a', houseId: 'h', title: 'Mop the floor', dueDate: _day(0)),
      ]),
    );
    await settle(tester);

    await tester.tap(find.text('Later'));
    await settle(tester);
    expect(find.text('NOT NOW? REMIND ME'), findsOneWidget);
    expect(find.text('Done, with a photo or note'), findsOneWidget);
    expect(find.text('Worth 10 points.'), findsOneWidget);
  });

  testWidgets('opens the chore from a notification link', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(user)),
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
          currentHouseIdProvider.overrideWith(FixedHouseIdNotifier.new),
          housesProvider.overrideWith((ref) => Stream.value(const [])),
          houseMembersProvider.overrideWith((ref) async => const []),
          choresProvider.overrideWith(
            (ref) => Stream.value([
              Chore(
                id: 'x',
                houseId: 'h',
                title: 'Feed the cat',
                dueDate: _day(3),
              ),
            ]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const TodayScreen(choreId: 'x'),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('NOT NOW? REMIND ME'), findsOneWidget);
  });
}
