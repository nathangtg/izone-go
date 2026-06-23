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
  final String? week;
  final List<ClassEntry> classes;

  TimetableResponse({
    this.week,
    required this.classes,
  });

  factory TimetableResponse.fromJson(Map<String, dynamic> json) {
    var list = json['classes'] as List? ?? [];
    List<ClassEntry> classesList = list.map((i) => ClassEntry.fromJson(i)).toList();
    
    return TimetableResponse(
      week: json['week'],
      classes: classesList,
    );
  }
}
