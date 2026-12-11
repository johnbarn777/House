import '../chores/models/chore.dart';
import '../house_notes/models/house_note.dart';

/// What the big card at the top of Today is showing.
enum HeroKind {
  /// Your most urgent open chore, due today.
  next,

  /// Your oldest chore that was due before today.
  overdue,

  /// Nothing left for today.
  clear,

  /// You're on time off: no chores for you until you're back.
  away,
}

/// Something someone else in the house did recently: finished a chore or
/// left a note. Exactly one of [chore] and [note] is set.
class HouseActivity {
  HouseActivity.chore(Chore this.chore)
    : note = null,
      userId = chore.completedBy!,
      at = chore.completedAt!;

  HouseActivity.note(HouseNote this.note)
    : chore = null,
      userId = note.creatorId,
      at = note.createdAt;

  final Chore? chore;
  final HouseNote? note;
  final String userId;
  final DateTime at;
}

/// Everything Today shows, worked out from the house's chores. Built by
/// [buildToday], a pure function, so it can be tested without Firebase.
class TodayView {
  const TodayView({
    required this.hero,
    required this.heroKind,
    required this.alsoToday,
    required this.thisWeek,
    required this.anytime,
    required this.doneToday,
    required this.totalToday,
    required this.earnedToday,
    required this.activity,
    this.awayUntil,
  });

  /// The day you're back, while you're on time off.
  final DateTime? awayUntil;

  /// Null when [heroKind] is [HeroKind.clear] or [HeroKind.away].
  final Chore? hero;
  final HeroKind heroKind;

  /// Today's other chores: open ones first (overdue, then by due time), then
  /// the ones you already finished today.
  final List<Chore> alsoToday;

  /// Open chores due in the next six days, soonest first.
  final List<Chore> thisWeek;

  /// Open chores with no due date.
  final List<Chore> anytime;

  final int doneToday;

  /// Done plus still open, counting the hero.
  final int totalToday;

  /// Points from chores you finished today.
  final int earnedToday;

  /// Chores other people finished and notes they left in the last 24
  /// hours, newest first.
  final List<HouseActivity> activity;

  /// The first chore coming up after today, if any.
  Chore? get nextUp => thisWeek.isEmpty ? null : thisWeek.first;
}

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Yours if it's assigned to you or to nobody, or if everyone it's assigned
/// to is on time off ([away]), which opens it to the house.
bool _isMine(Chore c, String uid, Set<String> away) =>
    c.assignedToIds.isEmpty ||
    c.assignedToIds.contains(uid) ||
    c.assignedToIds.every(away.contains);

/// Sorts by due date, oldest first; chores without one go last.
int _byDue(Chore a, Chore b) {
  final ad = a.dueDate, bd = b.dueDate;
  if (ad == null && bd == null) return a.title.compareTo(b.title);
  if (ad == null) return 1;
  if (bd == null) return -1;
  final cmp = ad.compareTo(bd);
  return cmp != 0 ? cmp : a.title.compareTo(b.title);
}

/// Works out Today for [uid] at [now].
///
/// A chore is yours if it is assigned to you or to nobody, or if everyone
/// it's assigned to is in [awayIds]. While you're on time off ([awayUntil]
/// is ahead), nothing is yours and the hero is [HeroKind.away]. Due dates are
/// usually a date with no time (midnight), so "overdue" means due on an
/// earlier day, not earlier today.
TodayView buildToday({
  required List<Chore> chores,
  required String uid,
  required DateTime now,
  List<HouseNote> notes = const [],
  DateTime? awayUntil,
  Set<String> awayIds = const {},
}) {
  final today = _day(now);
  final away = awayUntil != null && now.isBefore(awayUntil);
  final tomorrow = today.add(const Duration(days: 1));
  final weekEnd = today.add(const Duration(days: 7));

  final open = away
      ? <Chore>[]
      : (chores
            .where((c) => !c.isCompleted && _isMine(c, uid, awayIds))
            .toList()
          ..sort(_byDue));

  final overdue = open
      .where((c) => c.dueDate != null && c.dueDate!.isBefore(today))
      .toList();
  final dueToday = open
      .where(
        (c) =>
            c.dueDate != null &&
            !c.dueDate!.isBefore(today) &&
            c.dueDate!.isBefore(tomorrow),
      )
      .toList();

  // Chores due today with a time still ahead of us (a snooze to "1 hour"
  // or "Tonight") wait behind ones that are due now.
  final dueNow = dueToday.where((c) => !c.dueDate!.isAfter(now)).toList();
  final dueLater = dueToday.where((c) => c.dueDate!.isAfter(now)).toList();

  Chore? hero;
  HeroKind kind;
  if (overdue.isNotEmpty) {
    hero = overdue.first;
    kind = HeroKind.overdue;
  } else if (dueNow.isNotEmpty) {
    hero = dueNow.first;
    kind = HeroKind.next;
  } else if (dueLater.isNotEmpty) {
    hero = dueLater.first;
    kind = HeroKind.next;
  } else {
    kind = away ? HeroKind.away : HeroKind.clear;
  }

  final doneTodayChores =
      chores
          .where(
            (c) =>
                c.isCompleted &&
                c.completedBy == uid &&
                c.completedAt != null &&
                !c.completedAt!.isBefore(today),
          )
          .toList()
        ..sort((a, b) => a.completedAt!.compareTo(b.completedAt!));

  final openToday = [...overdue, ...dueNow, ...dueLater]
    ..removeWhere((c) => c.id == hero?.id);

  final thisWeek = open
      .where(
        (c) =>
            c.dueDate != null &&
            !c.dueDate!.isBefore(tomorrow) &&
            c.dueDate!.isBefore(weekEnd),
      )
      .toList();
  final anytime = open.where((c) => c.dueDate == null).toList();

  final dayAgo = now.subtract(const Duration(hours: 24));
  final activity =
      chores
          .where(
            (c) =>
                c.isCompleted &&
                c.completedBy != null &&
                c.completedBy != uid &&
                c.completedAt != null &&
                c.completedAt!.isAfter(dayAgo),
          )
          .map(HouseActivity.chore)
          .followedBy(
            notes
                .where((n) => n.creatorId != uid && n.createdAt.isAfter(dayAgo))
                .map(HouseActivity.note),
          )
          .toList()
        ..sort((a, b) => b.at.compareTo(a.at));

  final openCount = openToday.length + (hero == null ? 0 : 1);
  return TodayView(
    hero: hero,
    heroKind: kind,
    alsoToday: [...openToday, ...doneTodayChores],
    thisWeek: thisWeek,
    anytime: anytime,
    doneToday: doneTodayChores.length,
    totalToday: doneTodayChores.length + openCount,
    earnedToday: doneTodayChores.fold(0, (sum, c) => sum + c.points),
    activity: activity,
    awayUntil: away ? awayUntil : null,
  );
}

/// "Good morning" until noon, "Good afternoon" until 5 PM, then evening.
String greetingFor(DateTime now) {
  if (now.hour < 12) return 'Good morning';
  if (now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdaysLong = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "Tuesday".
String weekdayName(DateTime t) => _weekdaysLong[t.weekday - 1];

/// "Tuesday, December 9".
String longDate(DateTime t) =>
    '${_weekdaysLong[t.weekday - 1]}, ${_months[t.month - 1]} ${t.day}';

/// "Dec 9".
String shortDate(DateTime t) =>
    '${_months[t.month - 1].substring(0, 3)} ${t.day}';

/// "8 PM", "8:30 PM".
String clockTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute == 0 ? '' : ':${t.minute.toString().padLeft(2, '0')}';
  return '$h$m ${t.hour < 12 ? 'AM' : 'PM'}';
}

bool _hasTime(DateTime t) => t.hour != 0 || t.minute != 0;

/// When a chore is due, said the way a person would: "Today", "Tonight,
/// 8 PM", "Yesterday", "Tomorrow", "Thu", "Dec 20", or null with no date.
String? dueLabel(Chore c, DateTime now) {
  final due = c.dueDate;
  if (due == null) return null;
  final today = _day(now);
  final days = _day(due).difference(today).inDays;
  final time = _hasTime(due) ? clockTime(due) : null;
  String withTime(String day) => time == null ? day : '$day, $time';
  if (days == 0) {
    if (time != null && due.hour >= 18) return 'Tonight, $time';
    return withTime('Today');
  }
  if (days == -1) return 'Yesterday';
  if (days < -1) return '${-days} days ago';
  if (days == 1) return withTime('Tomorrow');
  if (days < 7) return _weekdays[due.weekday - 1];
  return shortDate(due);
}

/// Short day for the This week column: "TUE".
String weekdayShort(DateTime t) => _weekdays[t.weekday - 1].toUpperCase();

/// "Daily", "Weekly", "Monthly", or null for one-off chores.
String? repeatLabel(RepeatSchedule r) => switch (r) {
  RepeatSchedule.none => null,
  RepeatSchedule.daily => 'Daily',
  RepeatSchedule.weekly => 'Weekly',
  RepeatSchedule.monthly => 'Monthly',
};

/// "Today · Daily", "Thu", "Anytime · Weekly".
String choreMeta(Chore c, DateTime now) {
  final parts = [dueLabel(c, now) ?? 'Anytime', ?repeatLabel(c.repeatSchedule)];
  return parts.join(' · ');
}

/// "2m", "3h", "Yesterday".
String agoLabel(DateTime then, DateTime now) {
  final d = now.difference(then);
  if (d.inMinutes < 1) return 'Now';
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  if (d.inHours < 24) return '${d.inHours}h';
  return 'Yesterday';
}

/// "Sam did take out the trash", "Priya left a note: Spare key".
String activityLine(HouseActivity item, String name) {
  final note = item.note;
  if (note != null) {
    final text = note.title.isEmpty ? note.content : note.title;
    return '$name left a note: $text';
  }
  return '$name did ${lowerFirst(item.chore!.title)}';
}

/// "Take out the trash" reads better mid-sentence as "take out the trash".
/// Leaves words like "TV" alone.
String lowerFirst(String title) {
  if (title.length < 2) return title;
  final second = title[1];
  if (second.toUpperCase() == second && second.toLowerCase() != second) {
    return title;
  }
  return '${title[0].toLowerCase()}${title.substring(1)}';
}

/// "Covering for Leo" on a chore that's on your list only because the people
/// it's assigned to are on time off. Null for your own and open chores.
String? coverLabel(Chore c, String uid, Map<String, String> names) {
  if (c.assignedToIds.isEmpty || c.assignedToIds.contains(uid)) return null;
  final who = [for (final id in c.assignedToIds) names[id] ?? 'a housemate'];
  return 'Covering for ${who.join(' and ')}';
}
