"""Tests for the attendance (absence records) HTML parser."""

import pytest

from scraper.parser.attendance import (
    parse_attendance,
    _parse_date_2y,
    AttendanceResponse,
    AbsenceRecord,
)


# ── Sample HTML fixtures ──────────────────────────────────────────────────────

SAMPLE_ATTENDANCE_HTML = """
<html><body>
<div>
  <div><div><div>
    <table class="table table-bordered">
      <tbody>
        <tr class="izoneThead">
          <th class="tableHeader_bg">Subject Code</th>
          <th class="tableHeader_bg">Description</th>
          <th class="tableHeader_bg">Class Type</th>
          <th class="tableHeader_bg">Group</th>
          <th class="tableHeader_bg">Date</th>
          <th class="tableHeader_bg">Session</th>
          <th class="tableHeader_bg">Reason</th>
        </tr>
        <tr class="odd_cls">
          <td>SWE3033</td><td>SOFTWARE PROCESSES</td><td>P</td><td>3</td>
          <td>29-JUL-26</td><td>10:00 AM</td><td></td>
        </tr>
        <tr class="even_cls">
          <td>CSC3209</td><td>SOFTWARE ARCHITECTURE AND DESIGN PATTERNS</td><td>L</td><td>1</td>
          <td>28-JUL-26</td><td>02:00 PM</td><td>Medical Leave</td>
        </tr>
        <tr class="odd_cls">
          <td>SWE3033</td><td>SOFTWARE PROCESSES</td><td>P</td><td>3</td>
          <td>22-JUL-26</td><td>10:00 AM</td><td>   </td>
        </tr>
      </tbody>
    </table>
  </div></div></div>
</div>
</body></html>
"""


EMPTY_TABLE_HTML = """
<html><body>
<div>
  <table class="table table-bordered">
    <tbody>
      <tr class="izoneThead">
        <th class="tableHeader_bg">Subject Code</th>
        <th class="tableHeader_bg">Description</th>
        <th class="tableHeader_bg">Class Type</th>
        <th class="tableHeader_bg">Group</th>
        <th class="tableHeader_bg">Date</th>
        <th class="tableHeader_bg">Session</th>
        <th class="tableHeader_bg">Reason</th>
      </tr>
    </tbody>
  </table>
</div>
</body></html>
"""


ALERT_PLACEHOLDER_HTML = """
<html><body>
<div>
  <table class="table table-bordered">
    <tbody>
      <tr class="izoneThead">
        <th class="tableHeader_bg">Subject Code</th>
        <th class="tableHeader_bg">Description</th>
        <th class="tableHeader_bg">Class Type</th>
        <th class="tableHeader_bg">Group</th>
        <th class="tableHeader_bg">Date</th>
        <th class="tableHeader_bg">Session</th>
        <th class="tableHeader_bg">Reason</th>
      </tr>
      <tr>
        <td class="alert alert-danger" colspan="7"></td>
      </tr>
    </tbody>
  </table>
</div>
</body></html>
"""


NO_TABLE_HTML = """
<html><body>
<div><p>Nothing here</p></div>
</body></html>
"""


# ── _parse_date_2y ────────────────────────────────────────────────────────────

def test_parse_date_2y_standard():
    assert _parse_date_2y("29-JUL-26") == "2026-07-29"


def test_parse_date_2y_january():
    assert _parse_date_2y("10-JAN-25") == "2025-01-10"


def test_parse_date_2y_december():
    assert _parse_date_2y("31-DEC-24") == "2024-12-31"


def test_parse_date_2y_with_whitespace():
    assert _parse_date_2y("  29-JUL-26  ") == "2026-07-29"


def test_parse_date_2y_leading_zero_day():
    assert _parse_date_2y("01-MAR-26") == "2026-03-01"


# ── parse_attendance — normal data ────────────────────────────────────────────

def test_attendance_returns_response():
    result = parse_attendance(SAMPLE_ATTENDANCE_HTML)
    assert isinstance(result, AttendanceResponse)


def test_attendance_record_count():
    result = parse_attendance(SAMPLE_ATTENDANCE_HTML)
    assert len(result.absences) == 3


def test_first_absence_record():
    result = parse_attendance(SAMPLE_ATTENDANCE_HTML)
    rec = result.absences[0]

    assert rec.subject_code == "SWE3033"
    assert rec.description == "SOFTWARE PROCESSES"
    assert rec.class_type == "P"
    assert rec.group == 3
    assert rec.date == "2026-07-29"
    assert rec.session == "10:00 AM"
    assert rec.reason is None  # empty cell → None


def test_second_absence_with_reason():
    result = parse_attendance(SAMPLE_ATTENDANCE_HTML)
    rec = result.absences[1]

    assert rec.subject_code == "CSC3209"
    assert rec.description == "SOFTWARE ARCHITECTURE AND DESIGN PATTERNS"
    assert rec.class_type == "L"
    assert rec.group == 1
    assert rec.date == "2026-07-28"
    assert rec.session == "02:00 PM"
    assert rec.reason == "Medical Leave"


def test_whitespace_only_reason_is_none():
    """Whitespace-only reason cells should normalize to None."""
    result = parse_attendance(SAMPLE_ATTENDANCE_HTML)
    rec = result.absences[2]
    assert rec.reason is None


def test_class_type_stored_as_is():
    """Class type is free-form, stored as-is without enum validation."""
    result = parse_attendance(SAMPLE_ATTENDANCE_HTML)
    assert result.absences[0].class_type == "P"
    assert result.absences[1].class_type == "L"


def test_header_row_skipped():
    """The izoneThead header row should not appear as an absence record."""
    result = parse_attendance(SAMPLE_ATTENDANCE_HTML)
    for rec in result.absences:
        assert rec.subject_code != "Subject Code"


# ── parse_attendance — edge cases ─────────────────────────────────────────────

def test_empty_table_returns_empty_list():
    """Table with only a header row → zero absences, not an error."""
    result = parse_attendance(EMPTY_TABLE_HTML)
    assert result.absences == []


def test_alert_placeholder_returns_empty_list():
    """Alert-danger placeholder row → zero absences, not an error."""
    result = parse_attendance(ALERT_PLACEHOLDER_HTML)
    assert result.absences == []


def test_no_table_returns_empty_list():
    """Missing table entirely → empty response, not an error."""
    result = parse_attendance(NO_TABLE_HTML)
    assert result.absences == []


REAL_IZONE_ATTENDANCE_HTML = """
<div class="col-xs-12">
    <div class="visible-xs">
    <div class="alert alert-warning hidden-print text-center table-alert" style="display: none;">
    Slide your screen to the right and left to view more content.		</div>
    </div>
    <div class="table-responsive">
    <table class="table table-bordered">
    <tbody><tr class="izoneThead">
    <th class="tableHeader_bg">Subject Code</th>
    <th class="tableHeader_bg">Description</th>
    <th class="tableHeader_bg">Class Type</th>
    <th class="tableHeader_bg">Group</th>
    <th class="tableHeader_bg">Date</th>
    <th class="tableHeader_bg">Session</th>
    <th class="tableHeader_bg">Reason</th>
    </tr>
    <tr class="odd_cls"><td>SWE3033</td><td>SOFTWARE PROCESSES</td><td>P</td><td>3</td><td>29-JUL-26</td><td>10:00 AM</td><td></td></tr>
    <tr class="even_cls"><td>CSC3209</td><td>SOFTWARE ARCHITECTURE AND DESIGN PATTERNS</td><td>P</td><td>3</td><td>28-JUL-26</td><td>10:00 AM</td><td></td></tr>
    <tr class="odd_cls"><td>CSC2074</td><td>MOBILE APPLICATION DEVELOPMENT</td><td>P</td><td>4</td><td>23-JUL-26</td><td>04:00 PM</td><td></td></tr>
    <tr class="even_cls"><td>CSC3209</td><td>SOFTWARE ARCHITECTURE AND DESIGN PATTERNS</td><td>P</td><td>3</td><td>21-JUL-26</td><td>10:00 AM</td><td></td></tr>
    <tr class="odd_cls"><td>CSC3209</td><td>SOFTWARE ARCHITECTURE AND DESIGN PATTERNS</td><td>P</td><td>3</td><td>14-JUL-26</td><td>10:00 AM</td><td></td></tr>
    <tr class="even_cls"><td>SWE3033</td><td>SOFTWARE PROCESSES</td><td>P</td><td>3</td><td>01-JUL-26</td><td>10:00 AM</td><td></td></tr>
    <tr class="odd_cls"><td>CSC3209</td><td>SOFTWARE ARCHITECTURE AND DESIGN PATTERNS</td><td>P</td><td>3</td><td>30-JUN-26</td><td>10:00 AM</td><td></td></tr>
    <tr class="even_cls"><td>SWE3033</td><td>SOFTWARE PROCESSES</td><td>L</td><td>1</td><td>29-JUN-26</td><td>03:30 PM</td><td></td></tr>
    <tr class="odd_cls"><td>CSC2074</td><td>MOBILE APPLICATION DEVELOPMENT</td><td>L</td><td>1</td><td>09-JUN-26</td><td>01:00 PM</td><td></td></tr>
    <tr class="even_cls"><td>CSC3209</td><td>SOFTWARE ARCHITECTURE AND DESIGN PATTERNS</td><td>P</td><td>3</td><td>09-JUN-26</td><td>10:00 AM</td><td></td></tr>
    <tr class="odd_cls"><td>SWE3033</td><td>SOFTWARE PROCESSES</td><td>L</td><td>1</td><td>18-MAY-26</td><td>04:00 PM</td><td></td></tr>
    </tbody></table>
    </div>
</div>
"""


def test_attendance_user_snippet():
    """Real iZone attendance structure must return all 11 records."""
    result = parse_attendance(REAL_IZONE_ATTENDANCE_HTML)
    assert len(result.absences) == 11

    rec1 = result.absences[0]
    assert rec1.subject_code == "SWE3033"
    assert rec1.description == "SOFTWARE PROCESSES"
    assert rec1.class_type == "P"
    assert rec1.group == 3
    assert rec1.date == "2026-07-29"
    assert rec1.session == "10:00 AM"
    assert rec1.reason is None

    rec11 = result.absences[10]
    assert rec11.subject_code == "SWE3033"
    assert rec11.date == "2026-05-18"


# ── Model construction ────────────────────────────────────────────────────────

def test_absence_record_model():
    rec = AbsenceRecord(
        subject_code="TEST101",
        description="TEST SUBJECT",
        class_type="P",
        group=1,
        date="2026-01-15",
        session="09:00 AM",
        reason=None,
    )
    assert rec.reason is None
    assert rec.group == 1


def test_attendance_response_empty():
    resp = AttendanceResponse(absences=[])
    assert resp.absences == []

