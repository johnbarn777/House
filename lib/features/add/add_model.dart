import '../chores/models/chore.dart';
import '../fridge/models/fridge_item.dart';
import '../house_notes/models/house_note.dart';
import '../today/today_model.dart';

/// What the + sheet makes.
enum AddKind { chore, fridge, note }

/// Starter chores offered while the field is empty.
const choreIdeas = [
  'Take out the bins',
  'Do the dishes',
  'Vacuum',
  'Clean the bathroom',
  'Laundry',
  'Water the plants',
];

/// A note is one block of text: the first line is its title and the rest its
/// body. One line makes a title with no body.
({String title, String content}) splitNoteText(String text) {
  final trimmed = text.trim();
  final i = trimmed.indexOf('\n');
  if (i < 0) return (title: trimmed, content: '');
  return (
    title: trimmed.substring(0, i).trim(),
    content: trimmed.substring(i + 1).trim(),
  );
}

/// The text a note opens with when edited: the reverse of [splitNoteText].
String noteText(HouseNote note) => [
  if (note.title.isNotEmpty) note.title,
  if (note.content.isNotEmpty) note.content,
].join('\n');

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Quick choices for when a chore is due. "This weekend" is the coming
/// Saturday, left out on a weekend because Today covers it.
List<(String, DateTime?)> whenOptions(DateTime now) {
  final today = _day(now);
  final saturday = today.add(Duration(days: DateTime.saturday - now.weekday));
  return [
    ('Today', today),
    ('Tomorrow', today.add(const Duration(days: 1))),
    if (now.weekday < DateTime.friday) ('This weekend', saturday),
    ('Anytime', null),
  ];
}

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "Anytime", "Today", "Tomorrow", "Saturday" within the week, else "Dec 20".
String whenLabel(DateTime? due, DateTime now) {
  if (due == null) return 'Anytime';
  final days = _day(due).difference(_day(now)).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  if (days > 1 && days < 7) return _weekdays[due.weekday - 1];
  return shortDate(due);
}

/// "Anyone", "You", "Leo", "Leo and Sam", "You, Leo and 2 more".
String whoLabel(Set<String> ids, String? me, Map<String, String> names) {
  if (ids.isEmpty) return 'Anyone';
  final labels = [
    if (me != null && ids.contains(me)) 'You',
    for (final id in ids)
      if (id != me) names[id] ?? 'Housemate',
  ];
  if (labels.length == 1) return labels.first;
  if (labels.length == 2) return '${labels[0]} and ${labels[1]}';
  return '${labels[0]}, ${labels[1]} and ${labels.length - 2} more';
}

/// "Doesn't repeat", "Every day", "Every week", "Every month".
String repeatsLabel(RepeatSchedule r) => switch (r) {
  RepeatSchedule.none => "Doesn't repeat",
  RepeatSchedule.daily => 'Every day',
  RepeatSchedule.weekly => 'Every week',
  RepeatSchedule.monthly => 'Every month',
};

/// Names of things bought before and not on the list now, most recently
/// bought first: the likeliest things to need again.
List<String> recentBuys(List<FridgeItem> items, {int limit = 6}) {
  final candidates = items.where((i) => !i.isOnShoppingList).toList()
    ..sort((a, b) {
      final at = a.lastPurchased, bt = b.lastPurchased;
      if (at == null && bt == null) return a.name.compareTo(b.name);
      if (at == null) return 1;
      if (bt == null) return -1;
      return bt.compareTo(at);
    });
  final seen = <String>{};
  return [
    for (final i in candidates)
      if (seen.add(i.name.trim().toLowerCase())) i.name.trim(),
  ].take(limit).toList();
}

/// The item already called [name], ignoring case and spaces, so adding
/// "milk" again puts the old Milk back on the list instead of a twin.
FridgeItem? findItemNamed(List<FridgeItem> items, String name) {
  final key = name.trim().toLowerCase();
  for (final i in items) {
    if (i.name.trim().toLowerCase() == key) return i;
  }
  return null;
}
