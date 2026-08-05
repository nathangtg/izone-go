class ClassEntry {
  final String day;
  final String date;
  final String time;
  final String code;
  final String subject;
  final String grouping;
  final String venue;
  final String lecturer;

  ClassEntry({
    required this.day,
    required this.date,
    required this.time,
    required this.code,
    required this.subject,
    required this.grouping,
    required this.venue,
    required this.lecturer,
  });

  factory ClassEntry.fromJson(Map<String, dynamic> json) {
    return ClassEntry(
      day: json['day'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      code: json['code'] ?? '',
      subject: json['subject'] ?? '',
      grouping: json['grouping'] ?? '',
      venue: json['venue'] ?? '',
      lecturer: json['lecturer'] ?? '',
    );
  }
}

class TimetableResponse {
  final List<ClassEntry> classes;

  TimetableResponse({required this.classes});

  factory TimetableResponse.fromJson(Map<String, dynamic> json) {
    final list = json['classes'] as List? ?? [];
    return TimetableResponse(
      classes: list.map((i) => ClassEntry.fromJson(i)).toList(),
    );
  }
}

/// A flat list — each entry carries its own date since the backend has no
/// week/period grouping concept for exams.
class ExamEntry {
  final String day;
  final String date;
  final String time;
  final String code;
  final String subject;
  final String venue;
  final String seatNo;

  ExamEntry({
    required this.day,
    required this.date,
    required this.time,
    required this.code,
    required this.subject,
    required this.venue,
    required this.seatNo,
  });

  factory ExamEntry.fromJson(Map<String, dynamic> json) {
    return ExamEntry(
      day: json['day'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      code: json['code'] ?? '',
      subject: json['subject'] ?? '',
      venue: json['venue'] ?? '',
      seatNo: json['seat_no'] ?? '',
    );
  }
}

class ExamTimetableResponse {
  final List<ExamEntry> exams;

  ExamTimetableResponse({required this.exams});

  factory ExamTimetableResponse.fromJson(Map<String, dynamic> json) {
    final list = json['exams'] as List? ?? [];
    return ExamTimetableResponse(
      exams: list.map((i) => ExamEntry.fromJson(i)).toList(),
    );
  }
}
