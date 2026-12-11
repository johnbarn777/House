import '../today/today_model.dart';

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// A quick choice on the Time off sheet: what it's called, and the day
/// you're back.
class TimeOffOption {
  const TimeOffOption(this.label, this.back);

  final String label;

  /// Midnight at the start of the day you're back.
  final DateTime back;
}

/// "Just today", "Through the weekend" (Thursday to Sunday only), "A week".
List<TimeOffOption> timeOffOptions(DateTime now) {
  final today = _day(now);
  final toMonday = (DateTime.monday + 7 - today.weekday) % 7;
  return [
    TimeOffOption('Just today', today.add(const Duration(days: 1))),
    if (today.weekday >= DateTime.thursday)
      TimeOffOption(
        'Through the weekend',
        today.add(Duration(days: toMonday == 0 ? 7 : toMonday)),
      ),
    TimeOffOption('A week', today.add(const Duration(days: 7))),
  ];
}

/// "Back tomorrow", "Back Monday", "Back Dec 21".
String backLabel(DateTime back, DateTime now) {
  final days = _day(back).difference(_day(now)).inDays;
  if (days <= 1) return 'Back tomorrow';
  if (days < 7) return 'Back ${weekdayName(back)}';
  return 'Back ${shortDate(back)}';
}
