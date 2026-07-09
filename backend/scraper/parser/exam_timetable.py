import re
from bs4 import BeautifulSoup, Tag
from pydantic import BaseModel


# Models

class ExamEntry(BaseModel):
    day:      str          # e.g. "Tuesday"
    date:     str          # e.g. "18 Aug 2026"
    time:     str          # e.g. "9:00 AM - 11:10 AM"
    code:     str          # e.g. "SWE3033"
    subject:  str          # e.g. "SOFTWARE PROCESSES"
    venue:    str          # e.g. "Q-5-(3-8), Sunway Square"
    seat_no:  str          # e.g. "U, 2"


class ExamTimetableResponse(BaseModel):
    exams: list[ExamEntry]


# Slot parser

def _parse_exam_slot(day: str, date: str, td: Tag) -> ExamEntry | None:
    """
    Parses a single <td> cell from the exam timetable into an ExamEntry.

    Expected HTML structure inside <td>:
        <span><strong>Time : </strong>9:00 AM - 11:10 AM</span>
        <strong>SWE3033 - SOFTWARE PROCESSES</strong>
        <span><strong>Venue : </strong>Q-5-(3-8), Sunway Square</span>
        <span><strong>Seat No. : </strong>U, 2</span>
    """
    text = td.get_text(separator="\n", strip=True)

    # Skip empty cells
    if not text:
        return None

    def extract(label: str) -> str:
        """Extract value following a 'Label :' pattern."""
        match = re.search(rf"{label}\s*:\s*(.+)", text)
        return match.group(1).strip() if match else ""

    # Subject line is the bold text: "SWE3033 - SOFTWARE PROCESSES"
    # Skip <strong> tags that contain labels like "Time", "Venue", "Seat No."
    subject_tag = None
    for strong in td.find_all("strong"):
        strong_text = strong.get_text(strip=True)
        if " - " in strong_text and not any(
            label in strong_text for label in ("Time", "Venue", "Seat No.")
        ):
            subject_tag = strong
            break

    full_subject = subject_tag.get_text(strip=True) if subject_tag else ""

    # Split "SWE3033 - SOFTWARE PROCESSES" → code + subject
    parts   = full_subject.split(" - ", 1)
    code    = parts[0].strip() if len(parts) > 0 else ""
    subject = parts[1].strip() if len(parts) > 1 else full_subject

    return ExamEntry(
        day=     day,
        date=    date,
        time=    extract("Time"),
        code=    code,
        subject= subject,
        venue=   extract("Venue"),
        seat_no= extract("Seat No."),
    )


# Main parser

def parse_exam_timetable(html: str) -> ExamTimetableResponse:
    """
    Parses the izone exam timetable HTML from /exam_timetable.

    Selector: #table-timetable
    XPath:    /html/body/div/div[8]/div[6]/div/div[3]

    Structure:
      <div id="table-timetable">
        <table>
          <tbody class="ttSlot">
            <tr>
              <th>  Tuesday, 18 Aug 2026  </th>
              <td>  Exam slot details      </td>
            </tr>
          </tbody>
        </table>
      </div>
    """
    soup = BeautifulSoup(html, "lxml")

    container = soup.select_one("#table-timetable")
    if not container:
        return ExamTimetableResponse(exams=[])

    exams: list[ExamEntry] = []

    for row in container.select("tbody tr"):
        # Extract day + date from <th>
        th = row.find("th")
        if not th:
            continue

        day  = th.find("strong").get_text(strip=True) if th.find("strong") else ""
        date = th.find("span").get_text(strip=True)   if th.find("span")   else ""

        # Remove trailing comma from day (e.g. "Tuesday," → "Tuesday")
        day = day.rstrip(",")

        # Extract exam details from <td> cells
        slots = row.find_all("td")
        for td in slots:
            # Skip empty colspan slots
            if td.get("colspan") or not td.get_text(strip=True):
                continue

            entry = _parse_exam_slot(day, date, td)
            if entry:
                exams.append(entry)

    return ExamTimetableResponse(exams=exams)
