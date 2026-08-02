"""Tests for the exam results HTML parser."""

import pytest

from scraper.parser.exam_results import (
    parse_semester_options,
    parse_exam_results,
    parse_progress_report_url,
    find_default_semester_key,
    _parse_date,
    _parse_score,
    _parse_marks_table,
    AssessmentScore,
    SubjectResult,
    SemesterInfo,
    SemesterResult,
    ExamResultsResponse,
)


# ── Sample HTML fixtures ──────────────────────────────────────────────────────

SEMESTER_DROPDOWN_HTML = """
<html><body>
<div>
  <div>
    <div>
      <div>
        <select name="student_course_result" onchange="javascript:$('#select_form').submit();">
          <option value="SUNUNI|481BSE2|Bachelor of Software Engineering (Hons)|202504|Full Time|7|04-MAY-2026|28-AUG-2026|DSCCR" selected>
            481BSE2 (Full Time) | 202504 Semester 7
          </option>
          <option value="SUNUNI|481BSE2|Bachelor of Software Engineering (Hons)|202504|Full Time|6|04-JAN-2026|24-APR-2026|DSCCR">
            481BSE2 (Full Time) | 202504 Semester 6
          </option>
          <option value="SUNUNI|481BSE2|Bachelor of Software Engineering (Hons)|202504|Full Time|4|28-APR-2025|22-AUG-2025|DSCCR">
            481BSE2 (Full Time) | 202504 Semester 4
          </option>
          <option value="SUNCOL|DIIT|Diploma in Information Technology|202201|Full Time|1|10-JAN-2022|30-APR-2022|DIIT">
            DIIT (Full Time) | 202201 Semester 1
          </option>
        </select>
      </div>
    </div>
  </div>
</div>
</body></html>
"""


RESULTS_TABLE_HTML = """
<html><body>
<div>
  <div><div><div><div>
    <table>
      <thead>
        <tr>
          <th>Subject Code</th>
          <th>Subject Title</th>
          <th>Credit Hours</th>
          <th>Marks</th>
          <th>Total (%)</th>
          <th>Grade</th>
          <th class="no-print">Grading Scheme</th>
        </tr>
      </thead>
      <tbody>
        <tr class="even_cls yaha">
          <td> CSC2103 </td>
          <td> Data Structures &amp; Algorithms </td>
          <td> 4 </td>
          <td>
            <table class="table_examResult">
              <tr>
                <td>CONTINUOUS ASSESSMENT</td>
                <td>47.58 / 50</td>
              </tr>
              <tr>
                <td>FINAL ASSESSMENT</td>
                <td>41.00 / 50</td>
              </tr>
            </table>
          </td>
          <td> 89 </td>
          <td> A+ </td>
          <td class="no-print"> CGPA UG </td>
        </tr>
        <tr class="odd_cls yaha">
          <td> BAA1034 </td>
          <td> Principles of Business Analytics </td>
          <td> 3 </td>
          <td>
            <table class="table_examResult">
              <tr>
                <td>CONTINUOUS ASSESSMENT</td>
                <td>38.50 / 50</td>
              </tr>
              <tr>
                <td>FINAL ASSESSMENT</td>
                <td>31.25 / 50</td>
              </tr>
            </table>
          </td>
          <td> 70 </td>
          <td> B </td>
          <td class="no-print"> CGPA UG </td>
        </tr>
      </tbody>
    </table>
  </div></div></div></div>
</div>
</body></html>
"""


IN_PROGRESS_SUBJECT_HTML = """
<html><body>
<div>
  <div><div><div><div>
    <table>
      <thead>
        <tr>
          <th>Subject Code</th><th>Subject Title</th><th>Credit Hours</th>
          <th>Marks</th><th>Total (%)</th><th>Grade</th>
          <th class="no-print">Grading Scheme</th>
        </tr>
      </thead>
      <tbody>
        <tr class="even_cls yaha">
          <td> CSC1024 </td>
          <td> Programming Principles </td>
          <td> 4 </td>
          <td>
            <table class="table_examResult">
              <tr>
                <td>CONTINUOUS ASSESSMENT</td>
                <td> / 50</td>
              </tr>
              <tr>
                <td>FINAL ASSESSMENT</td>
                <td> / 50</td>
              </tr>
            </table>
          </td>
          <td>  </td>
          <td> EX </td>
          <td class="no-print"> CGPA UG </td>
        </tr>
      </tbody>
    </table>
  </div></div></div></div>
</div>
</body></html>
"""


NO_RESULTS_HTML = """
<html><body>
<div>
  <div><div><div><div>
    <table>
      <thead>
        <tr>
          <th>Subject Code</th><th>Subject Title</th><th>Credit Hours</th>
          <th>Marks</th><th>Total (%)</th><th>Grade</th>
          <th class="no-print">Grading Scheme</th>
        </tr>
      </thead>
      <tbody><tr class="yaha">
        <td class="alert alert-danger" colspan="7"></td>
      </tr></tbody>
    </table>
  </div></div></div></div>
</div>
</body></html>
"""


MISSING_SELECTOR_HTML = """
<html><body>
<div><p>Nothing useful here</p></div>
</body></html>
"""


# ── _parse_date ───────────────────────────────────────────────────────────────

def test_parse_date_standard():
    assert _parse_date("28-APR-2025") == "2025-04-28"


def test_parse_date_with_leading_zero():
    assert _parse_date("04-MAY-2026") == "2026-05-04"


def test_parse_date_january():
    assert _parse_date("10-JAN-2022") == "2022-01-10"


def test_parse_date_december():
    assert _parse_date("31-DEC-2025") == "2025-12-31"


def test_parse_date_with_whitespace():
    assert _parse_date("  28-APR-2025  ") == "2025-04-28"


# ── _parse_score ──────────────────────────────────────────────────────────────

def test_parse_score_normal():
    score = _parse_score("47.58 / 50")
    assert score.scored == 47.58
    assert score.max == 50.0


def test_parse_score_blank_numerator():
    score = _parse_score(" / 50")
    assert score.scored is None
    assert score.max == 50.0


def test_parse_score_integer_values():
    score = _parse_score("41 / 50")
    assert score.scored == 41.0
    assert score.max == 50.0


def test_parse_score_no_slash():
    score = _parse_score("no slash here")
    assert score.scored is None
    assert score.max == 0


# ── parse_semester_options ────────────────────────────────────────────────────

def test_semester_options_count():
    semesters = parse_semester_options(SEMESTER_DROPDOWN_HTML)
    assert len(semesters) == 4


def test_semester_options_first_entry():
    semesters = parse_semester_options(SEMESTER_DROPDOWN_HTML)
    first = semesters[0]

    assert first.institution_code == "SUNUNI"
    assert first.program_code == "481BSE2"
    assert first.program_name == "Bachelor of Software Engineering (Hons)"
    assert first.intake_code == "202504"
    assert first.study_mode == "Full Time"
    assert first.semester_number == 7
    assert first.start_date == "2026-05-04"
    assert first.end_date == "2026-08-28"
    assert first.grading_scheme == "DSCCR"


def test_semester_options_verbatim_key():
    """semester_key must be the exact raw pipe-delimited value string."""
    semesters = parse_semester_options(SEMESTER_DROPDOWN_HTML)
    expected = "SUNUNI|481BSE2|Bachelor of Software Engineering (Hons)|202504|Full Time|7|04-MAY-2026|28-AUG-2026|DSCCR"
    assert semesters[0].semester_key == expected


def test_semester_options_multiple_programs():
    """Must handle both SUNUNI and SUNCOL entries under one account."""
    semesters = parse_semester_options(SEMESTER_DROPDOWN_HTML)
    institution_codes = {s.institution_code for s in semesters}
    assert "SUNUNI" in institution_codes
    assert "SUNCOL" in institution_codes


def test_semester_options_diploma_entry():
    semesters = parse_semester_options(SEMESTER_DROPDOWN_HTML)
    diploma = semesters[-1]

    assert diploma.institution_code == "SUNCOL"
    assert diploma.program_code == "DIIT"
    assert diploma.program_name == "Diploma in Information Technology"
    assert diploma.grading_scheme == "DIIT"
    assert diploma.semester_number == 1
    assert diploma.start_date == "2022-01-10"
    assert diploma.end_date == "2022-04-30"


def test_semester_options_missing_select_raises():
    """Must raise ValueError on schema drift, not silently return empty."""
    with pytest.raises(ValueError, match="Semester selector not found"):
        parse_semester_options(MISSING_SELECTOR_HTML)


# ── find_default_semester_key ─────────────────────────────────────────────────

def test_find_default_semester_key_selected():
    key = find_default_semester_key(SEMESTER_DROPDOWN_HTML)
    expected = "SUNUNI|481BSE2|Bachelor of Software Engineering (Hons)|202504|Full Time|7|04-MAY-2026|28-AUG-2026|DSCCR"
    assert key == expected


def test_find_default_semester_key_no_select():
    key = find_default_semester_key(MISSING_SELECTOR_HTML)
    assert key is None


def test_find_default_semester_key_no_selected_attr():
    """When no option has 'selected', fall back to first option."""
    html = """
    <html><body>
    <select name="student_course_result">
      <option value="A|B|C|D|E|1|01-JAN-2025|30-JUN-2025|X">First</option>
      <option value="A|B|C|D|E|2|01-JUL-2025|31-DEC-2025|X">Second</option>
    </select>
    </body></html>
    """
    key = find_default_semester_key(html)
    assert key == "A|B|C|D|E|1|01-JAN-2025|30-JUN-2025|X"


# ── parse_exam_results — normal data ─────────────────────────────────────────

# ── parse_exam_results — normal data ─────────────────────────────────────────

def test_results_available_status():
    status, subjects, _ = parse_exam_results(RESULTS_TABLE_HTML)
    assert status == "RESULTS_AVAILABLE"


def test_results_subject_count():
    _, subjects, _ = parse_exam_results(RESULTS_TABLE_HTML)
    assert len(subjects) == 2


def test_results_first_subject():
    _, subjects, _ = parse_exam_results(RESULTS_TABLE_HTML)
    subj = subjects[0]

    assert subj.code == "CSC2103"
    assert subj.title == "Data Structures & Algorithms"
    assert subj.credit_hours == 4
    assert subj.total_percent == 89
    assert subj.grade == "A+"
    assert subj.in_progress is False


def test_results_first_subject_assessments():
    _, subjects, _ = parse_exam_results(RESULTS_TABLE_HTML)
    subj = subjects[0]

    assert subj.continuous_assessment.scored == 47.58
    assert subj.continuous_assessment.max == 50.0
    assert subj.final_assessment.scored == 41.0
    assert subj.final_assessment.max == 50.0


def test_results_second_subject():
    _, subjects, _ = parse_exam_results(RESULTS_TABLE_HTML)
    subj = subjects[1]

    assert subj.code == "BAA1034"
    assert subj.title == "Principles of Business Analytics"
    assert subj.credit_hours == 3
    assert subj.total_percent == 70
    assert subj.grade == "B"
    assert subj.in_progress is False


# ── parse_exam_results — in-progress subject ─────────────────────────────────

def test_in_progress_subject():
    _, subjects, _ = parse_exam_results(IN_PROGRESS_SUBJECT_HTML)
    assert len(subjects) == 1
    subj = subjects[0]

    assert subj.code == "CSC1024"
    assert subj.title == "Programming Principles"
    assert subj.credit_hours == 4
    assert subj.grade == "EX"
    assert subj.in_progress is True
    assert subj.total_percent is None


def test_in_progress_subject_blank_scores():
    _, subjects, _ = parse_exam_results(IN_PROGRESS_SUBJECT_HTML)
    subj = subjects[0]

    assert subj.continuous_assessment.scored is None
    assert subj.continuous_assessment.max == 50.0
    assert subj.final_assessment.scored is None
    assert subj.final_assessment.max == 50.0


# ── parse_exam_results — no results published ────────────────────────────────

def test_no_results_published_status():
    status, subjects, report_url = parse_exam_results(NO_RESULTS_HTML)
    assert status == "NO_RESULTS_PUBLISHED"
    assert report_url is None


def test_no_results_published_empty_subjects():
    _, subjects, report_url = parse_exam_results(NO_RESULTS_HTML)
    assert subjects == []
    assert report_url is None


# ── parse_progress_report_url ─────────────────────────────────────────────────

PROGRESS_REPORT_LINK_HTML = """
<html><body>
<div>
  <ol><li>Breadcrumb 1</li></ol>
  <ol>
    <a id="downloadReportDiv"
       onclick="showDownloadPasswordMessage()"
       href="https://izone.sunway.edu.my/result/download_progress_report/01ef88256a5e409016de04afc879e06a0f134f81/202504"
       class="no-print btn btn-default">
      <span class="glyphicon glyphicon-download-alt"></span> Progress Report
    </a>
  </ol>
</div>
</body></html>
"""

PROGRESS_REPORT_RELATIVE_HTML = """
<html><body>
<div>
  <a id="downloadReportDiv"
     href="/result/download_progress_report/01ef88256a5e409016de04afc879e06a0f134f81/202504">
    Progress Report
  </a>
</div>
</body></html>
"""


def test_parse_progress_report_url_found():
    url = parse_progress_report_url(PROGRESS_REPORT_LINK_HTML)
    assert url == "https://izone.sunway.edu.my/result/download_progress_report/01ef88256a5e409016de04afc879e06a0f134f81/202504"


def test_parse_progress_report_url_relative_converted():
    url = parse_progress_report_url(PROGRESS_REPORT_RELATIVE_HTML)
    assert url == "https://izone.sunway.edu.my/result/download_progress_report/01ef88256a5e409016de04afc879e06a0f134f81/202504"


def test_parse_progress_report_url_missing_on_no_results():
    url = parse_progress_report_url(NO_RESULTS_HTML)
    assert url is None


def test_parse_progress_report_url_missing_selector():
    url = parse_progress_report_url(MISSING_SELECTOR_HTML)
    assert url is None


# ── parse_exam_results — schema drift ────────────────────────────────────────

def test_missing_table_raises():
    """Must raise ValueError on schema drift, not silently return empty."""
    with pytest.raises(ValueError, match="Results table container not found"):
        parse_exam_results(MISSING_SELECTOR_HTML)


# ── Pydantic model construction ──────────────────────────────────────────────

def test_semester_result_model():
    """SemesterResult can be constructed with parsed data."""
    info = SemesterInfo(
        semester_key="SUNUNI|481BSE2|Test|202504|Full Time|4|28-APR-2025|22-AUG-2025|DSCCR",
        institution_code="SUNUNI",
        program_code="481BSE2",
        program_name="Test",
        intake_code="202504",
        study_mode="Full Time",
        semester_number=4,
        start_date="2025-04-28",
        end_date="2025-08-22",
        grading_scheme="DSCCR",
    )

    result = SemesterResult(
        semester=info,
        status="NO_RESULTS_PUBLISHED",
        subjects=[],
        progress_report_url="https://izone.sunway.edu.my/result/download_progress_report/abc/202504",
    )

    assert result.status == "NO_RESULTS_PUBLISHED"
    assert result.subjects == []
    assert result.semester.semester_number == 4
    assert result.progress_report_url == "https://izone.sunway.edu.my/result/download_progress_report/abc/202504"


def test_exam_results_response_model():
    """ExamResultsResponse holds a list of SemesterResults."""
    response = ExamResultsResponse(semesters=[])
    assert response.semesters == []

