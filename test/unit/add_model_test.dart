import 'package:flutter_app/features/add/add_model.dart';
import 'package:flutter_app/features/fridge/models/fridge_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('splitNoteText takes the first line as the title', () {
    expect(splitNoteText('  Wi-Fi  '), (title: 'Wi-Fi', content: ''));
    expect(splitNoteText('Wi-Fi\nhouse-guest / tea4two\n'), (
      title: 'Wi-Fi',
      content: 'house-guest / tea4two',
    ));
  });

  test('whenOptions offers the weekend only early in the week', () {
    final wednesday = DateTime(2026, 12, 9, 15);
    final labels = whenOptions(wednesday).map((o) => o.$1).toList();
    expect(labels, ['Today', 'Tomorrow', 'This weekend', 'Anytime']);
    expect(whenOptions(wednesday)[2].$2, DateTime(2026, 12, 12));

    final friday = DateTime(2026, 12, 11);
    expect(
      whenOptions(friday).map((o) => o.$1),
      isNot(contains('This weekend')),
    );
  });

  test('whenLabel speaks like a person', () {
    final now = DateTime(2026, 12, 9, 15);
    expect(whenLabel(null, now), 'Anytime');
    expect(whenLabel(DateTime(2026, 12, 9), now), 'Today');
    expect(whenLabel(DateTime(2026, 12, 10), now), 'Tomorrow');
    expect(whenLabel(DateTime(2026, 12, 12), now), 'Saturday');
    expect(whenLabel(DateTime(2026, 12, 25), now), 'Dec 25');
  });

  test('whoLabel names people, you first', () {
    const names = {'a': 'Ava', 'l': 'Leo', 's': 'Sam', 'p': 'Priya'};
    expect(whoLabel({}, 'a', names), 'Anyone');
    expect(whoLabel({'a'}, 'a', names), 'You');
    expect(whoLabel({'l', 'a'}, 'a', names), 'You and Leo');
    expect(whoLabel({'l', 's', 'p', 'a'}, 'a', names), 'You, Leo and 2 more');
  });

  test('recentBuys lists bought things off the list, newest first', () {
    FridgeItem item(String name, {DateTime? bought, bool listed = false}) =>
        FridgeItem(
          id: name,
          name: name,
          category: FridgeCategory.other,
          houseId: 'h',
          lastPurchased: bought,
          isOnShoppingList: listed,
        );
    final items = [
      item('Rice'),
      item('Milk', bought: DateTime(2026, 12, 1)),
      item('Eggs', bought: DateTime(2026, 12, 8)),
      item('Bread', bought: DateTime(2026, 12, 9), listed: true),
    ];
    expect(recentBuys(items), ['Eggs', 'Milk', 'Rice']);
    expect(findItemNamed(items, ' milk ')?.id, 'Milk');
    expect(findItemNamed(items, 'oat milk'), isNull);
  });
}
