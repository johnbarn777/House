import '../chores/models/chore.dart';
import '../house_notes/models/house_note.dart';
import '../today/today_model.dart';

/// What one housemate has been up to, for the People section.
class PersonWeek {
  const PersonWeek({required this.done, this.next});

  /// Chores they finished in the past 7 days.
  final int done;

  /// Their soonest open chore (undated ones last), if any.
  final Chore? next;

  static const empty = PersonWeek(done: 0);
}

/// Weekly stats for each of [memberIds]. Pure, so it is easy to test.
Map<String, PersonWeek> buildPeopleWeek({
  required List<Chore> chores,
  required List<String> memberIds,
  required DateTime now,
}) {
  final since = now.subtract(const Duration(days: 7));
  final result = <String, PersonWeek>{};
  for (final id in memberIds) {
    final done = chores
        .where(
          (c) =>
              c.isCompleted &&
              c.completedBy == id &&
              c.completedAt != null &&
              c.completedAt!.isAfter(since),
        )
        .length;
    final open =
        chores
            .where((c) => !c.isCompleted && c.assignedToIds.contains(id))
            .toList()
          ..sort(_byDue);
    result[id] = PersonWeek(done: done, next: open.firstOrNull);
  }
  return result;
}

int _byDue(Chore a, Chore b) {
  final ad = a.dueDate, bd = b.dueDate;
  if (ad == null && bd == null) return a.title.compareTo(b.title);
  if (ad == null) return 1;
  if (bd == null) return -1;
  return ad.compareTo(bd);
}

/// "3 done · next: Vacuum living room", "Nothing done yet · all caught up".
String personSummary(PersonWeek w) {
  final done = w.done == 0 ? 'Nothing done yet' : '${w.done} done';
  final next = w.next == null ? 'all caught up' : 'next: ${w.next!.title}';
  return '$done · $next';
}

/// Pinned notes first (newest first), then the rest (newest first).
({List<HouseNote> pinned, List<HouseNote> other}) splitNotes(
  List<HouseNote> notes,
) {
  final sorted = [...notes]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return (
    pinned: sorted.where((n) => n.isPinned).toList(),
    other: sorted.where((n) => !n.isPinned).toList(),
  );
}

/// "Just now", "5m ago", "2h ago", "Yesterday", "Mon", "Dec 5".
String sinceLabel(DateTime then, DateTime now) {
  final d = now.difference(then);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(then.year, then.month, then.day);
  final days = today.difference(day).inDays;
  if (days == 0) return '${d.inHours}h ago';
  if (days == 1) return 'Yesterday';
  if (days < 7) {
    final w = weekdayShort(then);
    return w[0] + w.substring(1).toLowerCase();
  }
  return shortDate(then);
}

/// "Priya, yesterday".
String noteByline(HouseNote note, String? author, DateTime now) {
  final when = sinceLabel(note.createdAt, now);
  final lower = when == 'Yesterday' || when == 'Just now'
      ? when.toLowerCase()
      : when;
  return author == null ? when : '$author, $lower';
}
