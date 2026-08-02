from datetime import datetime

from bs4 import BeautifulSoup, Tag
from pydantic import BaseModel


# Models

class AssessmentScore(BaseModel):
    """A single assessment component score (e.g. 41.00 / 50)."""
    scored: float | None   # None when ungraded (blank numerator)
    max:    float


class SubjectResult(BaseModel):
    """A single subject row from the exam results table."""
    code:                  str                # e.g. "BAA1034"
    title:                 str                # e.g. "Principles of Business Analytics"
    credit_hours:          int
    continuous_assessment: AssessmentScore
    final_assessment:      AssessmentScore
    total_percent:         int | None         # None when in progress
    grade:                 str                # e.g. "A+", "B", "EX"
    in_progress:           bool               # True when grade == "EX"


class SemesterInfo(BaseModel):
    """Parsed semester metadata from a <select> option value."""
    semester_key:     str    # raw pipe-delimited value, stored verbatim
    institution_code: str    # e.g. "SUNUNI"
    program_code:     str    # e.g. "481BSE2"
    program_name:     str    # e.g. "Bachelor of Software Engineering (Hons)"
    intake_code:      str    # e.g. "202504"
    study_mode:       str    # e.g. "Full Time"
    semester_number:  int
    start_date:       str    # ISO "YYYY-MM-DD"
    end_date:         str    # ISO "YYYY-MM-DD"
    grading_scheme:   str    # e.g. "DSCCR"


class SemesterResult(BaseModel):
    """Results for a single semester."""
    semester:            SemesterInfo
    status:              str                    # "RESULTS_AVAILABLE" or "NO_RESULTS_PUBLISHED"
    subjects:            list[SubjectResult]
    progress_report_url: str | None = None



class ExamResultsResponse(BaseModel):
    """Top-level response containing results for all semesters."""
    semesters: list[SemesterResult]


# Helpers

def _parse_date(date_str: str) -> str:
    """
    Convert DD-MON-YYYY (e.g. '28-APR-2025') to ISO 'YYYY-MM-DD'.

    Uses strptime with %d-%b-%Y which handles 3-letter English month
    abbreviations in a locale-safe way.
    """
    dt = datetime.strptime(date_str.strip(), "%d-%b-%Y")
    return dt.strftime("%Y-%m-%d")


def _parse_score(text: str) -> AssessmentScore:
    """
    Parse a score string like '41.00 / 50' or ' / 50' into an AssessmentScore.

    When the numerator is blank/whitespace, scored is None (ungraded).
    """
    parts = text.split("/")
    if len(parts) != 2:
        return AssessmentScore(scored=None, max=0)

    numerator = parts[0].strip()
    denominator = parts[1].strip()

    scored = float(numerator) if numerator else None
    max_val = float(denominator) if denominator else 0

    return AssessmentScore(scored=scored, max=max_val)


def _parse_marks_table(td: Tag) -> tuple[AssessmentScore, AssessmentScore]:
    """
    Parse the nested marks table inside the 4th <td> of a subject row.

    Expected structure:
        <table class="table_examResult">
          <tr>
            <td>CONTINUOUS ASSESSMENT</td>
            <td>41.00 / 50</td>
          </tr>
          <tr>
            <td>FINAL ASSESSMENT</td>
            <td>31.25 / 50</td>
          </tr>
        </table>
    """
    inner_table = td.find("table", class_="table_examResult")
    if not inner_table:
        return (
            AssessmentScore(scored=None, max=0),
            AssessmentScore(scored=None, max=0),
        )

    rows = inner_table.find_all("tr")

    continuous = AssessmentScore(scored=None, max=0)
    final = AssessmentScore(scored=None, max=0)

    for row in rows:
        cols = row.find_all("td")
        if len(cols) < 2:
            continue

        label = cols[0].get_text(strip=True).upper()
        score_text = cols[1].get_text(strip=True)

        if "CONTINUOUS" in label:
            continuous = _parse_score(score_text)
        elif "FINAL" in label:
            final = _parse_score(score_text)

    return continuous, final


# Parsers

def parse_semester_options(html: str) -> list[SemesterInfo]:
    """
    Parse all <option> elements from the semester <select> dropdown.

    Selector: select[name="student_course_result"]
    XPath:    /html/body/div/div[8]/div[3]/div

    Each option value is pipe-delimited with 9 fields:
        SUNUNI|481BSE2|Bachelor of Software Engineering (Hons)|202504|Full Time|7|04-MAY-2026|28-AUG-2026|DSCCR

    Raises ValueError if the selector is not found (schema drift detection).
    """
    soup = BeautifulSoup(html, "lxml")

    select = soup.find("select", attrs={"name": "student_course_result"})
    if not select:
        raise ValueError(
            "Semester selector not found — page structure may have changed"
        )

    semesters: list[SemesterInfo] = []

    for option in select.find_all("option"):
        value = option.get("value", "")
        if not value:
            continue

        parts = value.split("|")
        if len(parts) != 9:
            continue  # skip malformed options

        semesters.append(SemesterInfo(
            semester_key=value,
            institution_code=parts[0].strip(),
            program_code=parts[1].strip(),
            program_name=parts[2].strip(),
            intake_code=parts[3].strip(),
            study_mode=parts[4].strip(),
            semester_number=int(parts[5].strip()),
            start_date=_parse_date(parts[6]),
            end_date=_parse_date(parts[7]),
            grading_scheme=parts[8].strip(),
        ))

    return semesters


def find_default_semester_key(html: str) -> str | None:
    """
    Find the semester_key of the currently selected <option>.

    Returns the value of the option with the 'selected' attribute,
    or the first option's value if none is explicitly selected,
    or None if there are no options at all.
    """
    soup = BeautifulSoup(html, "lxml")

    select = soup.find("select", attrs={"name": "student_course_result"})
    if not select:
        return None

    # Look for explicitly selected option
    selected = select.find("option", selected=True)
    if selected:
        return selected.get("value")

    # Fall back to first option
    first = select.find("option")
    if first:
        return first.get("value")

    return None


def parse_progress_report_url(html: str) -> str | None:
    """
    Extract the Progress Report download link from a semester results page.

    XPath:    /html/body/div/div[7]/div/ol[2]/a
    Selector: a#downloadReportDiv

    Returns:
        Absolute URL string if the download link element exists and has an href.
        Returns None if absent (e.g. on NO_RESULTS_PUBLISHED semesters).
    """
    soup = BeautifulSoup(html, "lxml")

    a_tag = soup.find("a", id="downloadReportDiv")
    if not a_tag:
        a_tag = soup.select_one("ol:nth-of-type(2) a")
    if not a_tag:
        a_tag = soup.find("a", href=lambda h: h and "download_progress_report" in h)

    if not a_tag:
        return None

    href = a_tag.get("href", "").strip()
    if not href:
        return None

    if href.startswith("/"):
        return f"https://izone.sunway.edu.my{href}"

    return href


def parse_exam_results(html: str) -> tuple[str, list[SubjectResult], str | None]:
    """
    Parse the results table and optional progress report download URL from a semester results page.

    Selector: table inside the results container
    XPath:    /html/body/div/div[8]/div[5]/div/div[2]/table

    Returns:
        A tuple of (status, subjects, progress_report_url) where status is either
        "RESULTS_AVAILABLE" or "NO_RESULTS_PUBLISHED", and progress_report_url is
        the download URL string or None.

    Raises ValueError if the table container is missing (schema drift).
    """
    soup = BeautifulSoup(html, "lxml")
    progress_report_url = parse_progress_report_url(html)

    # Find the results table — look for tables with exam result structure
    # The table is inside a div container at the specified XPath
    tables = soup.find_all("table")

    # Find the correct results table by looking for one with subject data rows
    # or the no-results alert pattern
    result_table = None
    for table in tables:
        tbody = table.find("tbody")
        if not tbody:
            continue

        rows = tbody.find_all("tr")
        if not rows:
            continue

        # Check for no-results pattern
        first_row = rows[0]
        first_td = first_row.find("td")
        if first_td:
            td_classes = first_td.get("class", [])
            colspan = first_td.get("colspan")
            if "alert" in td_classes and "alert-danger" in td_classes and colspan == "7":
                return ("NO_RESULTS_PUBLISHED", [], None)

        # Check if this table has the expected column structure (7 columns)
        if len(first_row.find_all("td", recursive=False)) >= 6:
            result_table = table
            break

    if result_table is None:
        raise ValueError(
            "Results table container not found — page structure may have changed"
        )

    tbody = result_table.find("tbody")
    if not tbody:
        raise ValueError(
            "Results table container not found — page structure may have changed"
        )

    rows = tbody.find_all("tr")

    # Double-check for no-results pattern (single row with alert)
    if len(rows) == 1:
        td = rows[0].find("td")
        if td:
            td_classes = td.get("class", [])
            colspan = td.get("colspan")
            if "alert" in td_classes and "alert-danger" in td_classes and colspan == "7":
                return ("NO_RESULTS_PUBLISHED", [], None)

    subjects: list[SubjectResult] = []

    for row in rows:
        cols = row.find_all("td", recursive=False)
        if len(cols) < 6:
            continue  # skip header/malformed rows

        code          = cols[0].get_text(strip=True)
        title         = cols[1].get_text(strip=True)
        credit_text   = cols[2].get_text(strip=True)
        total_text    = cols[4].get_text(strip=True) if len(cols) > 4 else ""
        grade         = cols[5].get_text(strip=True) if len(cols) > 5 else ""

        # Parse credit hours
        try:
            credit_hours = int(credit_text)
        except (ValueError, TypeError):
            credit_hours = 0

        # Parse nested marks table from 4th column
        continuous, final = _parse_marks_table(cols[3])

        # Parse total percent
        total_percent: int | None = None
        if total_text:
            try:
                total_percent = int(total_text)
            except (ValueError, TypeError):
                total_percent = None

        # Determine in-progress status
        in_progress = grade == "EX"

        subjects.append(SubjectResult(
            code=code,
            title=title,
            credit_hours=credit_hours,
            continuous_assessment=continuous,
            final_assessment=final,
            total_percent=total_percent,
            grade=grade,
            in_progress=in_progress,
        ))

    return ("RESULTS_AVAILABLE", subjects, progress_report_url)

