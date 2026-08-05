/// `session_time`/`checkin_time` are combined date+time strings in
/// `DD-MM-YYYY, HH:MM` (24h) format — not directly `DateTime.parse`-able.
class CheckinHistoryItem {
  final String subjectCode;
  final String classType;
  final String group;
  final String sessionTime;
  final String checkinTime;

  CheckinHistoryItem({
    required this.subjectCode,
    required this.classType,
    required this.group,
    required this.sessionTime,
    required this.checkinTime,
  });

  factory CheckinHistoryItem.fromJson(Map<String, dynamic> json) {
    return CheckinHistoryItem(
      subjectCode: json['subject_code'] ?? '',
      classType: json['class_type'] ?? '',
      group: json['group'] ?? '',
      sessionTime: json['session_time'] ?? '',
      checkinTime: json['checkin_time'] ?? '',
    );
  }

  /// Returns null if the string doesn't match — callers should treat that
  /// entry as unsortable rather than crash.
  static DateTime? _parseCombined(String value) {
    final match = RegExp(r'^(\d{2})-(\d{2})-(\d{4}),\s*(\d{2}):(\d{2})$').firstMatch(value);
    if (match == null) return null;
    return DateTime(
      int.parse(match.group(3)!),
      int.parse(match.group(2)!),
      int.parse(match.group(1)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
    );
  }

  DateTime? get checkinDateTime => _parseCombined(checkinTime);
}

/// `group` is an int and `class_type` uses a different vocabulary
/// ("P"/"L") than checkin history's ("LECTURE"/"PRACTICAL"/etc.) — the two
/// are not interchangeable.
class AbsenceRecord {
  final String subjectCode;
  final String description;
  final String classType;
  final int group;
  final String date;
  final String session;
  final String? reason;

  AbsenceRecord({
    required this.subjectCode,
    required this.description,
    required this.classType,
    required this.group,
    required this.date,
    required this.session,
    required this.reason,
  });

  factory AbsenceRecord.fromJson(Map<String, dynamic> json) {
    return AbsenceRecord(
      subjectCode: json['subject_code'] ?? '',
      description: json['description'] ?? '',
      classType: json['class_type'] ?? '',
      group: json['group'] is int ? json['group'] as int : int.tryParse('${json['group']}') ?? 0,
      date: json['date'] ?? '',
      session: json['session'] ?? '',
      reason: json['reason'],
    );
  }

  DateTime? get dateTime => DateTime.tryParse(date);
}

class AttendanceResponse {
  final List<AbsenceRecord> absences;

  AttendanceResponse({required this.absences});

  factory AttendanceResponse.fromJson(Map<String, dynamic> json) {
    final list = json['absences'] as List? ?? [];
    return AttendanceResponse(
      absences: list.map((i) => AbsenceRecord.fromJson(i)).toList(),
    );
  }
}
