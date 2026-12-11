import '../../core/services/houses_repository.dart';
import '../chores/models/chore.dart';

/// How many people live in the house.
enum HomeSize {
  justMe('Just me'),
  two('2'),
  few('3–4'),
  many('5+');

  const HomeSize(this.label);
  final String label;
}

enum HomeType {
  apartment('Apartment'),
  house('House');

  const HomeType(this.label);
  final String label;
}

class StarterChore {
  const StarterChore(
    this.title, {
    required this.repeat,
    required this.points,
    required this.firstDueInDays,
  });

  final String title;
  final RepeatSchedule repeat;
  final int points;

  /// Days from today until it's first due, so a new house doesn't start
  /// with everything due at once.
  final int firstDueInDays;
}

/// A starter set of repeating chores for a new house. Everything is
/// editable after the house is made.
List<StarterChore> starterChores(HomeSize size, HomeType type) {
  final shared = size != HomeSize.justMe;
  final big = size == HomeSize.few || size == HomeSize.many;
  const daily = RepeatSchedule.daily;
  const weekly = RepeatSchedule.weekly;
  const monthly = RepeatSchedule.monthly;
  return [
    const StarterChore(
      'Do the dishes',
      repeat: daily,
      points: 5,
      firstDueInDays: 0,
    ),
    const StarterChore(
      'Wipe kitchen counters',
      repeat: daily,
      points: 5,
      firstDueInDays: 0,
    ),
    const StarterChore(
      'Take out the trash',
      repeat: weekly,
      points: 10,
      firstDueInDays: 1,
    ),
    if (type == HomeType.house)
      const StarterChore(
        'Put out the recycling',
        repeat: weekly,
        points: 10,
        firstDueInDays: 1,
      ),
    const StarterChore(
      'Vacuum the floors',
      repeat: weekly,
      points: 15,
      firstDueInDays: 2,
    ),
    const StarterChore(
      'Clean the bathroom',
      repeat: weekly,
      points: 25,
      firstDueInDays: 3,
    ),
    if (big)
      const StarterChore(
        'Mop the kitchen floor',
        repeat: weekly,
        points: 15,
        firstDueInDays: 4,
      ),
    if (shared)
      const StarterChore(
        'Tidy the living room',
        repeat: weekly,
        points: 10,
        firstDueInDays: 5,
      ),
    if (size == HomeSize.many)
      const StarterChore(
        'Restock toilet paper and soap',
        repeat: weekly,
        points: 5,
        firstDueInDays: 6,
      ),
    if (type == HomeType.house)
      const StarterChore(
        'Mow the lawn',
        repeat: weekly,
        points: 25,
        firstDueInDays: 6,
      ),
    const StarterChore(
      'Clean out the fridge',
      repeat: monthly,
      points: 15,
      firstDueInDays: 10,
    ),
  ];
}

/// The chores to save for a new house. Someone living alone gets them all;
/// a shared house leaves them open to anyone.
List<Chore> starterChoreDocs({
  required List<StarterChore> picked,
  required String houseId,
  required String userId,
  required HomeSize size,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  return [
    for (final s in picked)
      Chore(
        id: '',
        houseId: houseId,
        title: s.title,
        assignedToIds: size == HomeSize.justMe ? [userId] : const [],
        dueDate: today.add(Duration(days: s.firstDueInDays)),
        repeatSchedule: s.repeat,
        points: s.points,
      ),
  ];
}

/// Pulls a house code out of whatever was typed or pasted: a bare code,
/// "Code: K7Q2XM", or an invite link ending in /join/K7Q2XM.
String extractHouseCode(String raw) {
  final cleaned = raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  if (cleaned.length <= houseCodeLength) return cleaned;
  final words = RegExp('[A-Za-z0-9]+')
      .allMatches(raw)
      .map((m) => m[0]!.toUpperCase())
      .where((w) => w.length == houseCodeLength)
      .toList();
  return words.isNotEmpty ? words.last : cleaned.substring(0, houseCodeLength);
}

/// "Sam", "Sam and Priya", "Sam, Priya and Leo", "Sam, Priya and 3 more".
String namesLine(List<String> names) {
  if (names.isEmpty) return 'Nobody yet';
  if (names.length == 1) return names.first;
  if (names.length <= 3) {
    return '${names.sublist(0, names.length - 1).join(', ')} and '
        '${names.last}';
  }
  return '${names.take(2).join(', ')} and ${names.length - 2} more';
}

/// A default name for a new house from the person's first name.
String suggestedHouseName(String? displayName) {
  final first = displayName?.trim().split(RegExp(r'\s+')).first ?? '';
  return first.isEmpty ? '' : "$first's place";
}
