import re
from bs4 import BeautifulSoup
from pydantic import BaseModel, model_validator


class CheckinResponse(BaseModel):
    status:  str   # "success" | "error" | "warning" | "info"
    message: str


class CheckinHistoryItem(BaseModel):
    subject_code: str   # e.g. "SWE3033"
    class_type: str     # e.g. "LECTURE" | "PRACTICAL" | "TUTORIAL"
    group: str          # e.g. "1", "2A"
    session_time: str   # e.g. "08-06-2026, 16:00"
    checkin_time: str   # e.g. "08-06-2026, 16:14"

    @model_validator(mode="before")
    @classmethod
    def split_class_field(cls, data: dict) -> dict:
        if "raw_class" in data:
            match = re.match(
                r"^(?P<code>[A-Z]{2,5}\d{3,4}[A-Z]?)\s+(?P<type>LECTURE|PRACTICAL|TUTORIAL|LAB)\s+(?P<group>\w+)$",
                data.pop("raw_class").strip(),
                re.IGNORECASE,
            )
            if not match:
                raise ValueError(f"Cannot parse class field: {data.get('raw_class')!r}")
            data["subject_code"] = match.group("code").upper()
            data["class_type"]   = match.group("type").upper()
            data["group"]        = match.group("group")
        return data


_DATETIME_RE = re.compile(
    r"^\d{2}-\d{2}-\d{4},\s*\d{2}:\d{2}$"
)

def _parse_datetime(value: str, field: str) -> str:
    value = value.strip()
    if not _DATETIME_RE.match(value):
        raise ValueError(f"Unexpected {field} format: {value!r}")
    return value


def parse_checkin_history(html: str) -> list[CheckinHistoryItem]:
    """
    Parses izone check-in history table
    """
    soup = BeautifulSoup(html, "lxml")

    table = soup.select_one("#tab-icheckin .checkinbutton table")
    if not table:
        raise ValueError("Check-in table not found — selector may have changed")

    items = []
    for row in table.select("tbody tr"):
        cols = row.select("td")
        if len(cols) < 3:
            continue

        item = CheckinHistoryItem(
            raw_class    = cols[0].get_text(strip=True),
            session_time = _parse_datetime(cols[1].get_text(strip=True), "session_time"),
            checkin_time = _parse_datetime(cols[2].get_text(strip=True), "checkin_time"),
        )
        items.append(item)

    return items

_ALERT_CLASS_MAP = {
    "alert-success": "success",
    "alert-danger":  "error",
    "alert-warning": "warning",
    "alert-info":    "info",
}

def parse_checkin_response(html: str) -> CheckinResponse:
    """
    Parses the izone check-in POST response.

    iZone renders the result in #notification with an alert-* class
    indicating success/error and the message as inner text.
    """
    soup = BeautifulSoup(html, "lxml")

    el = soup.select_one("#notification")
    if not el:
        raise ValueError("Check-in notification element not found — selector may have changed")

    message = el.get_text(strip=True)
    if not message:
        raise ValueError("Check-in notification element is empty")

    classes = el.get("class", [])
    status = next(
        (_ALERT_CLASS_MAP[c] for c in classes if c in _ALERT_CLASS_MAP),
        "info",
    )

    return CheckinResponse(status=status, message=message)
