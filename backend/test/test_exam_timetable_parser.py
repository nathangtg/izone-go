"""Tests for the exam timetable HTML parser."""

from scraper.parser.exam_timetable import (
    parse_exam_timetable,
    ExamTimetableResponse,
    ExamEntry,
)


SAMPLE_HTML = """
<html><body>
<div id="table-timetable">
  <table data-role="table" class="print-12" data-showth="false" data-emptylabel="-">
    <thead class="ttSlot" style="display:none">
      <tr><th></th><th>Slot 1</th><th>Slot 2</th><th>Slot 3</th><th>Slot 4</th></tr>
    </thead>
    <tbody class="ttSlot">
      <tr class="">
        <th data-scope="row" class="">
          <center><strong>Tuesday</strong>,<br> <span>18 Aug 2026</span></center>
        </th>
        <td>
          <span><strong>Time : </strong>9:00 AM - 11:10 AM</span><br><br>
          <strong>SWE3033 - SOFTWARE PROCESSES</strong><br><br>
          <span><strong>Venue : </strong>Q-5-(3-8), Sunway Square</span><br>
          <span><strong>Seat No. : </strong>U, 2</span><br>
        </td>
      </tr>
      <tr class="table_border">
        <th data-scope="row" class="tr-off">
          <center><strong>Thursday</strong>,<br> <span>27 Aug 2026</span></center>
        </th>
        <td>
          <span><strong>Time : </strong>2:00 PM - 4:10 PM</span><br><br>
          <strong>CSC3209 - SOFTWARE ARCHITECTURE AND DESIGN PATTERNS</strong><br><br>
          <span><strong>Venue : </strong>NE-3-7/3-8, Sunway College</span><br>
          <span><strong>Seat No. : </strong>C, 21</span><br>
        </td>
      </tr>
    </tbody>
  </table>
  <br><br>
</div>
</body></html>
"""


def test_parse_exam_timetable_returns_two_entries():
    result = parse_exam_timetable(SAMPLE_HTML)
    assert isinstance(result, ExamTimetableResponse)
    assert len(result.exams) == 2


def test_first_exam_entry():
    result = parse_exam_timetable(SAMPLE_HTML)
    exam = result.exams[0]
    assert exam.day == "Tuesday"
    assert exam.date == "18 Aug 2026"
    assert exam.time == "9:00 AM - 11:10 AM"
    assert exam.code == "SWE3033"
    assert exam.subject == "SOFTWARE PROCESSES"
    assert exam.venue == "Q-5-(3-8), Sunway Square"
    assert exam.seat_no == "U, 2"


def test_second_exam_entry():
    result = parse_exam_timetable(SAMPLE_HTML)
    exam = result.exams[1]
    assert exam.day == "Thursday"
    assert exam.date == "27 Aug 2026"
    assert exam.time == "2:00 PM - 4:10 PM"
    assert exam.code == "CSC3209"
    assert exam.subject == "SOFTWARE ARCHITECTURE AND DESIGN PATTERNS"
    assert exam.venue == "NE-3-7/3-8, Sunway College"
    assert exam.seat_no == "C, 21"


def test_empty_html_returns_empty_list():
    result = parse_exam_timetable("<html><body></body></html>")
    assert result.exams == []


def test_no_table_timetable_div():
    html = '<html><body><div id="something-else"><table></table></div></body></html>'
    result = parse_exam_timetable(html)
    assert result.exams == []
