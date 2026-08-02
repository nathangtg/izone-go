from datetime import datetime

from bs4 import BeautifulSoup
from pydantic import BaseModel


# Models

class AbsenceRecord(BaseModel):
    """A single absence row from the attendance table."""
    subject_code: str            # e.g. "SWE3033"
    description:  str            # e.g. "SOFTWARE PROCESSES"
    class_type:   str            # e.g. "P", "L" — free-form, no enum
    group:        int
    date:         str            # ISO "YYYY-MM-DD"
    session:      str            # e.g. "10:00 AM"
    reason:       str | None     # None when no reason provided


class AttendanceResponse(BaseModel):
    """Flat list of absence records, most recent first."""
    absences: list[AbsenceRecord]


# Helpers

def _parse_date_2y(date_str: str) -> str:
    """
    Convert DD-MON-YY (e.g. '29-JUL-26') to ISO 'YYYY-MM-DD'.

    Uses strptime with %d-%b-%y which handles 2-digit year and
    3-letter English month abbreviations. Title-casing ensures
    consistent matching regardless of input letter casing.

    Note: This is intentionally separate from the exam results module's
    _parse_date which uses 4-digit years (%d-%b-%Y).
    """
    cleaned = date_str.strip().title()
    dt = datetime.strptime(cleaned, "%d-%b-%y")
    return dt.strftime("%Y-%m-%d")



# Parser

def parse_attendance(html: str) -> AttendanceResponse:
    """
    Parses the izone attendance page for absence records.

    Selector: table.table-bordered
    XPath:    /html/body/div/div[8]/div[3]/div/div[2]/table

    This table only contains absence records — every row is an absence.
    The header row lives inside <tbody> with class "izoneThead".
    Row parity classes (odd_cls / even_cls) are presentational only.

    Structure:
        <table class="table table-bordered">
          <tbody>
            <tr class="izoneThead">
              <th>Subject Code</th><th>Description</th><th>Class Type</th>
              <th>Group</th><th>Date</th><th>Session</th><th>Reason</th>
            </tr>
            <tr class="odd_cls">
              <td>SWE3033</td><td>SOFTWARE PROCESSES</td><td>P</td><td>3</td>
              <td>29-JUL-26</td><td>10:00 AM</td><td></td>
            </tr>
            ...
          </tbody>
        </table>

    Edge cases:
        - Zero absences: empty tbody (only header row) or a placeholder
          alert row similar to exam results. Returns empty list, not error.
        - Empty reason cells: normalized to None rather than "".
    """
    soup = BeautifulSoup(html, "lxml")

    # Find the target attendance table (scan all tables on the page)
    table = None
    for tbl in soup.find_all("table"):
        header_text = tbl.get_text(strip=True).lower()
        if "subject code" in header_text or "class type" in header_text:
            table = tbl
            break
        for tr in tbl.find_all("tr"):
            if len(tr.find_all("td", recursive=False)) >= 7:
                table = tbl
                break
        if table:
            break

    if not table:
        return AttendanceResponse(absences=[])

    absences: list[AbsenceRecord] = []

    for row in table.find_all("tr"):
        # Skip the header row
        if "izoneThead" in (row.get("class") or []):
            continue

        # Skip placeholder/alert rows (zero-absence edge case)
        first_td = row.find("td")
        if first_td:
            td_classes = first_td.get("class", [])
            if "alert" in td_classes:
                continue

        cols = row.find_all("td", recursive=False)
        if len(cols) < 7:
            continue


        subject_code = cols[0].get_text(strip=True)
        description  = cols[1].get_text(strip=True)
        class_type   = cols[2].get_text(strip=True)
        group_text   = cols[3].get_text(strip=True)
        date_text    = cols[4].get_text(strip=True)
        session      = cols[5].get_text(strip=True)
        reason_text  = cols[6].get_text(strip=True)

        # Parse group as integer
        try:
            group = int(group_text)
        except (ValueError, TypeError):
            group = 0

        # Convert date from DD-MON-YY to ISO
        try:
            date = _parse_date_2y(date_text)
        except ValueError:
            date = date_text  # fall back to raw if parsing fails

        # Normalize empty reason to None
        reason = reason_text if reason_text else None

        absences.append(AbsenceRecord(
            subject_code=subject_code,
            description=description,
            class_type=class_type,
            group=group,
            date=date,
            session=session,
            reason=reason,
        ))

    return AttendanceResponse(absences=absences)
