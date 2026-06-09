import re
from bs4 import BeautifulSoup, Tag
from pydantic import BaseModel


# Models
class ClassEntry(BaseModel):
    day:      str
    date:     str
    time:     str
    code:     str        # e.g. PRJ3213 (L)
    subject:  str        # e.g. CAPSTONE PROJECT 1
    grouping: str
    venue:    str
    lecturer: str


class TimetableResponse(BaseModel):
    week:    str | None = None
    classes: list[ClassEntry]


# Slot parser
def _parse_slot(day: str, date: str, td: Tag) -> ClassEntry | None:
    """
    Parses a single <td> slot into a ClassEntry
    """
    text = td.get_text(separator="\n", strip=True)

    # Empty slot (colspan="2" with no content)
    if not text:
        return None

    def extract(label: str) -> str:
        match = re.search(rf"{label}\s*:\s*(.+)", text)
        return match.group(1).strip() if match else ""

    # Subject line is the bold text: "PRJ3213 (L) - CAPSTONE PROJECT 1"
    subject_line = td.find("strong", recursive=True)
    # Skip the "Time :" strong tags, get the one with the subject
    subject_tag = None
    for strong in td.find_all("strong"):
        if "-" in strong.get_text() and "Time" not in strong.get_text():
            subject_tag = strong
            break

    full_subject = subject_tag.get_text(strip=True) if subject_tag else ""

    # Split "PRJ3213 (L) - CAPSTONE PROJECT 1" → code + subject
    parts = full_subject.split(" - ", 1)
    code    = parts[0].strip() if len(parts) > 0 else ""
    subject = parts[1].strip() if len(parts) > 1 else full_subject

    return ClassEntry(
        day=      day,
        date=     date,
        time=     extract("Time"),
        code=     code,
        subject=  subject,
        grouping= extract("Grouping"),
        venue=    extract("Venue"),
        lecturer= extract("Lecturer"),
    )


# Main parser 
def parse_timetable(html: str) -> TimetableResponse:
    """
    Parses izone timetable HTML.

    Structure:
      <tr>
        <th>  Monday, 8 Jun 2026  </th>
        <td>  Slot 1 class        </td>
        <td>  Slot 2 class        </td>   ← may be empty or colspan=2
      </tr>
    """
    soup = BeautifulSoup(html, "lxml")

    container = soup.select_one("#table-timetable")
    if not container:
        return TimetableResponse(classes=[])

    classes: list[ClassEntry] = []

    for row in container.select("tbody tr"):
        # Extract day + date from <th> 
        th = row.find("th")
        if not th:
            continue

        day  = th.find("strong").get_text(strip=True) if th.find("strong") else ""
        date = th.find("span").get_text(strip=True)   if th.find("span")   else ""

        # Extract slots from <td>s 
        slots = row.find_all("td")
        for td in slots:
            # Skip empty colspan slots (Friday/Saturday/Sunday)
            if td.get("colspan") or not td.get_text(strip=True):
                continue

            entry = _parse_slot(day, date, td)
            if entry:
                classes.append(entry)

    return TimetableResponse(classes=classes)