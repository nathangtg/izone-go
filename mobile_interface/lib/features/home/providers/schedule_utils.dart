import '../../timetable/models/timetable_models.dart';

/// Parses "D Mon YYYY" dates and "H:MM AM/PM - H:MM AM/PM" time ranges.
class ScheduleTime {
  final DateTime start;
  final DateTime end;

  ScheduleTime({required this.start, required this.end});

  bool get isLiveNow {
    final now = DateTime.now();
    return now.isAfter(start) && now.isBefore(end);
  }

  bool get isUpcoming => DateTime.now().isBefore(start);

  static const _months = {
    'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
    'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12,
  };

  static DateTime? _parseDate(String date) {
    final match = RegExp(r'^(\d{1,2})\s+(\w{3})\s+(\d{4})$').firstMatch(date.trim());
    if (match == null) return null;
    final month = _months[match.group(2)];
    if (month == null) return null;
    return DateTime(int.parse(match.group(3)!), month, int.parse(match.group(1)!));
  }

  static DateTime? _parseTimeOfDay(DateTime day, String time) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false).firstMatch(time.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  /// Null if the strings don't match the expected format.
  static ScheduleTime? tryParse(String date, String time) {
    final day = _parseDate(date);
    if (day == null) return null;

    final parts = time.split(RegExp(r'\s*-\s*'));
    if (parts.length != 2) return null;

    final start = _parseTimeOfDay(day, parts[0]);
    final end = _parseTimeOfDay(day, parts[1]);
    if (start == null || end == null) return null;

    return ScheduleTime(start: start, end: end);
  }
}

class UpcomingClass {
  final ClassEntry entry;
  final ScheduleTime schedule;

  UpcomingClass({required this.entry, required this.schedule});
}

/// The two classes closest to now; a currently-live class still counts.
List<UpcomingClass> nextTwoClasses(List<ClassEntry> classes) {
  final now = DateTime.now();
  final parsed = <UpcomingClass>[];
  for (final entry in classes) {
    final schedule = ScheduleTime.tryParse(entry.date, entry.time);
    if (schedule == null) continue;
    if (schedule.end.isBefore(now)) continue;
    parsed.add(UpcomingClass(entry: entry, schedule: schedule));
  }
  parsed.sort((a, b) => a.schedule.start.compareTo(b.schedule.start));
  return parsed.take(2).toList();
}

class UpcomingExam {
  final ExamEntry entry;
  final ScheduleTime schedule;

  UpcomingExam({required this.entry, required this.schedule});
}

/// The single closest upcoming exam, or null if none exist.
UpcomingExam? closestUpcomingExam(List<ExamEntry> exams) {
  final now = DateTime.now();
  UpcomingExam? closest;
  for (final entry in exams) {
    final schedule = ScheduleTime.tryParse(entry.date, entry.time);
    if (schedule == null) continue;
    if (schedule.end.isBefore(now)) continue;
    if (closest == null || schedule.start.isBefore(closest.schedule.start)) {
      closest = UpcomingExam(entry: entry, schedule: schedule);
    }
  }
  return closest;
}
