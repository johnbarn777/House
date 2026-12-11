import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/onboarding/start_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extractHouseCode reads codes, pasted text and invite links', () {
    expect(extractHouseCode('k7q'), 'K7Q');
    expect(extractHouseCode('k7q2xm'), 'K7Q2XM');
    expect(extractHouseCode('K7 Q2-XM'), 'K7Q2XM');
    expect(extractHouseCode('Code: K7Q2XM'), 'K7Q2XM');
    expect(
      extractHouseCode('https://house-backend.web.app/join/k7q2xm'),
      'K7Q2XM',
    );
    expect(extractHouseCode('ABCDEFGH'), 'ABCDEF');
  });

  test('starter chores follow the size and kind of home', () {
    List<String> titles(HomeSize s, HomeType t) =>
        starterChores(s, t).map((c) => c.title).toList();

    final alone = titles(HomeSize.justMe, HomeType.apartment);
    expect(alone, contains('Do the dishes'));
    expect(alone, isNot(contains('Tidy the living room')));
    expect(alone, isNot(contains('Mow the lawn')));

    final bigHouse = titles(HomeSize.many, HomeType.house);
    expect(
      bigHouse,
      containsAll([
        'Mow the lawn',
        'Put out the recycling',
        'Mop the kitchen floor',
        'Restock toilet paper and soap',
        'Tidy the living room',
      ]),
    );
    expect(bigHouse.toSet(), hasLength(bigHouse.length), reason: 'no repeats');
  });

  test('starter chore docs: yours when alone, open to anyone otherwise', () {
    final now = DateTime(2026, 12, 10, 15);
    final picked = starterChores(HomeSize.justMe, HomeType.apartment);

    final alone = starterChoreDocs(
      picked: picked,
      houseId: 'H',
      userId: 'me',
      size: HomeSize.justMe,
      now: now,
    );
    expect(alone.every((c) => c.assignedToIds.single == 'me'), isTrue);
    expect(alone.first.dueDate, DateTime(2026, 12, 10));
    expect(alone.every((c) => c.repeatSchedule != RepeatSchedule.none), isTrue);

    final shared = starterChoreDocs(
      picked: picked,
      houseId: 'H',
      userId: 'me',
      size: HomeSize.two,
      now: now,
    );
    expect(shared.every((c) => c.assignedToIds.isEmpty), isTrue);
    final trash = shared.firstWhere((c) => c.title == 'Take out the trash');
    expect(trash.dueDate, DateTime(2026, 12, 11));
  });

  test('namesLine and suggestedHouseName', () {
    expect(namesLine([]), 'Nobody yet');
    expect(namesLine(['Sam']), 'Sam');
    expect(namesLine(['Sam', 'Priya']), 'Sam and Priya');
    expect(namesLine(['Sam', 'Priya', 'Leo']), 'Sam, Priya and Leo');
    expect(namesLine(['Sam', 'Priya', 'Leo', 'Ava']), 'Sam, Priya and 2 more');
    expect(suggestedHouseName('Ava Stone'), "Ava's place");
    expect(suggestedHouseName(null), '');
    expect(suggestedHouseName('  '), '');
  });
}
