import 'package:flutter_app/core/models/house.dart';
import 'package:flutter_app/core/services/house_memory.dart';
import 'package:flutter_app/features/houses/invite.dart';
import 'package:flutter_app/features/onboarding/start_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('pickHouse', () {
    test('reopens the last house while you still belong to it', () {
      expect(pickHouse(['A', 'B'], 'B'), 'B');
    });

    test('falls back to the first house', () {
      expect(pickHouse(['A', 'B'], 'gone'), 'A');
      expect(pickHouse(['A', 'B'], null), 'A');
    });

    test('is null with no houses', () {
      expect(pickHouse([], 'A'), isNull);
    });
  });

  test('HouseMemory keeps the choice across launches', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await HouseMemory.load();
    expect(first.lastHouseId, isNull);
    first.remember('M0MS01');
    first.remember(null);
    await Future<void>.delayed(Duration.zero);

    final next = await HouseMemory.load();
    expect(next.lastHouseId, 'M0MS01');
  });

  test('a pasted invite message gives back the code', () {
    final house = House(
      id: 'K7Q2XM',
      houseName: 'The Lighthouse',
      members: const ['a'],
    );
    final message = inviteMessage(house);
    expect(message, contains('The Lighthouse'));
    expect(extractHouseCode(message), 'K7Q2XM');
  });
}
