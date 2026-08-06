/// `scored` is null when not yet graded, not necessarily 0.
class AssessmentScore {
  final double? scored;
  final double max;

  AssessmentScore({required this.scored, required this.max});

  factory AssessmentScore.fromJson(Map<String, dynamic> json) {
    return AssessmentScore(
      scored: (json['scored'] as num?)?.toDouble(),
      max: (json['max'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// `total_percent` is null while `in_progress` is true (grade "EX").
class SubjectResult {
  final String code;
  final String title;
  final int creditHours;
  final AssessmentScore continuousAssessment;
  final AssessmentScore finalAssessment;
  final int? totalPercent;
  final String grade;
  final bool inProgress;

  SubjectResult({
    required this.code,
    required this.title,
    required this.creditHours,
    required this.continuousAssessment,
    required this.finalAssessment,
    required this.totalPercent,
    required this.grade,
    required this.inProgress,
  });

  factory SubjectResult.fromJson(Map<String, dynamic> json) {
    return SubjectResult(
      code: json['code'] ?? '',
      title: json['title'] ?? '',
      creditHours: json['credit_hours'] is int
          ? json['credit_hours'] as int
          : int.tryParse('${json['credit_hours']}') ?? 0,
      continuousAssessment: AssessmentScore.fromJson(
        json['continuous_assessment'] as Map<String, dynamic>? ?? const {},
      ),
      finalAssessment: AssessmentScore.fromJson(
        json['final_assessment'] as Map<String, dynamic>? ?? const {},
      ),
      totalPercent: (json['total_percent'] as num?)?.toInt(),
      grade: json['grade'] ?? '',
      inProgress: json['in_progress'] ?? false,
    );
  }
}

class SemesterInfo {
  final String semesterKey;
  final String institutionCode;
  final String programCode;
  final String programName;
  final String intakeCode;
  final String studyMode;
  final int semesterNumber;
  final String startDate;
  final String endDate;
  final String gradingScheme;

  SemesterInfo({
    required this.semesterKey,
    required this.institutionCode,
    required this.programCode,
    required this.programName,
    required this.intakeCode,
    required this.studyMode,
    required this.semesterNumber,
    required this.startDate,
    required this.endDate,
    required this.gradingScheme,
  });

  factory SemesterInfo.fromJson(Map<String, dynamic> json) {
    return SemesterInfo(
      semesterKey: json['semester_key'] ?? '',
      institutionCode: json['institution_code'] ?? '',
      programCode: json['program_code'] ?? '',
      programName: json['program_name'] ?? '',
      intakeCode: json['intake_code'] ?? '',
      studyMode: json['study_mode'] ?? '',
      semesterNumber: json['semester_number'] is int
          ? json['semester_number'] as int
          : int.tryParse('${json['semester_number']}') ?? 0,
      startDate: json['start_date'] ?? '',
      endDate: json['end_date'] ?? '',
      gradingScheme: json['grading_scheme'] ?? '',
    );
  }

  /// e.g. "481BSE2 (Full Time) | 202502 Semester 6"
  String get label => '$programCode ($studyMode) | $intakeCode Semester $semesterNumber';
}

/// `status` is "RESULTS_AVAILABLE" or "NO_RESULTS_PUBLISHED".
class SemesterResult {
  final SemesterInfo semester;
  final String status;
  final List<SubjectResult> subjects;
  final String? progressReportUrl;

  SemesterResult({
    required this.semester,
    required this.status,
    required this.subjects,
    required this.progressReportUrl,
  });

  factory SemesterResult.fromJson(Map<String, dynamic> json) {
    final list = json['subjects'] as List? ?? [];
    return SemesterResult(
      semester: SemesterInfo.fromJson(json['semester'] as Map<String, dynamic>? ?? const {}),
      status: json['status'] ?? '',
      subjects: list.map((e) => SubjectResult.fromJson(e as Map<String, dynamic>)).toList(),
      progressReportUrl: json['progress_report_url'],
    );
  }

  bool get hasResults => status == 'RESULTS_AVAILABLE';
}

class ExamResultsResponse {
  final List<SemesterResult> semesters;

  ExamResultsResponse({required this.semesters});

  factory ExamResultsResponse.fromJson(Map<String, dynamic> json) {
    final list = json['semesters'] as List? ?? [];
    return ExamResultsResponse(
      semesters: list.map((e) => SemesterResult.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
