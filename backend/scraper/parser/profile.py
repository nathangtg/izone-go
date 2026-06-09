import re
from bs4 import BeautifulSoup
from pydantic import BaseModel


# Model
class ProfileResponse(BaseModel):
    name:            str
    student_id:      str
    programme:       str
    programme_code:  str        # e.g. 481BSE2
    intake:          str        # e.g. 202504
    study_mode:      str
    semester:        str
    semester_period: str
    photo_url:       str | None = None


# Parser
def parse_profile(html: str) -> ProfileResponse:
    """
    Parses izone dashboard profile panel.

    Selector: #panel-dashboard-profile
    XPath:    /html/body/div/div[8]/div[2]/div[1]
    """
    soup = BeautifulSoup(html, "lxml")

    container = soup.select_one("#panel-dashboard-profile")
    if not container:
        raise ValueError("Profile panel not found — selector may have changed")

    # Name + Student ID from panel heading
    # "NATHAN ALDYTH PRANANTA GINTING (22099865)"
    heading = container.select_one(".panel-heading").get_text(strip=True)
    heading_match = re.match(r"^(.+?)\s*\((\d+)\)$", heading)
    name       = heading_match.group(1).strip() if heading_match else heading
    student_id = heading_match.group(2).strip() if heading_match else ""

    # Photo URL
    img = container.select_one("#photo-profile img")
    photo_url = img["src"] if img else None

    # dl > dt/dd pairs
    fields = {}
    dl = container.select_one("dl.dl-horizontal")
    if dl:
        dts = dl.find_all("dt")
        dds = dl.find_all("dd")
        for dt, dd in zip(dts, dds):
            key   = dt.get_text(strip=True).lower().replace(" ", "_")
            value = dd.get_text(strip=True)
            fields[key] = value

    # Programme split: "Bachelor of Software Engineering (Hons) (481BSE2)"
    programme_raw  = fields.get("programme", "")
    programme_match = re.match(r"^(.+?)\s*\(([^)]+)\)$", programme_raw)
    programme      = programme_match.group(1).strip() if programme_match else programme_raw
    programme_code = programme_match.group(2).strip() if programme_match else ""

    return ProfileResponse(
        name=            name,
        student_id=      student_id,
        programme=       programme,
        programme_code=  programme_code,
        intake=          fields.get("intake", ""),
        study_mode=      fields.get("study_mode", ""),
        semester=        fields.get("semester", ""),
        semester_period= fields.get("semester_period", ""),
        photo_url=       photo_url,
    )