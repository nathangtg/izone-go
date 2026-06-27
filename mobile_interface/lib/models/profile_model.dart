class ProfileModel {
  final String name;
  final String studentId;
  final String programme;
  final String programmeCode;
  final String intake;
  final String studyMode;
  final String semester;
  final String semesterPeriod;
  final String? photoUrl;

  ProfileModel({
    required this.name,
    required this.studentId,
    required this.programme,
    required this.programmeCode,
    required this.intake,
    required this.studyMode,
    required this.semester,
    required this.semesterPeriod,
    this.photoUrl,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) => ProfileModel(
    name: json['name'] ?? '',
    studentId: json['student_id'] ?? '',
    programme: json['programme'] ?? '',
    programmeCode: json['programme_code'] ?? '',
    intake: json['intake'] ?? '',
    studyMode: json['study_mode'] ?? '',
    semester: json['semester'] ?? '',
    semesterPeriod: json['semester_period'] ?? '',
    photoUrl: json['photo_url'],
  );
}
