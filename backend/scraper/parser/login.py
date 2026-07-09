import re
from bs4 import BeautifulSoup
from pydantic import BaseModel


# Models

class LoginError(BaseModel):
    """Structured error returned when izone rejects credentials."""
    message:      str       # raw error text from #msg
    max_attempts: int = 5   # izone suspends after 5 failed attempts


# Parser

def parse_login_error(html: str) -> LoginError | None:
    """
    Inspects the izone login page response for the red error message.

    Selector:  #msg
    XPath:     /html/body/div/div[6]/div/div/form/div[1]/div/div
    Parent:    div#initHide .panel-body.izone-panel-body

    The error div is only present (with display:block) after a failed login:
        <div style="font-size:11px;color:#FF3333" id="msg">
          Invalid Student ID or Password. Login will be suspended after 5 failed attempts ...
        </div>

    Returns a LoginError if the error message is found, otherwise None.
    """
    soup = BeautifulSoup(html, "lxml")

    # Primary detection: the #msg element with red error text
    msg_el = soup.select_one("#msg")
    if not msg_el:
        return None

    msg_text = msg_el.get_text(strip=True)
    if not msg_text:
        return None

    # Also check that the parent panel is visible (display:block)
    # The parent container #initHide is set to display:block via JS on error
    parent_panel = soup.select_one("#initHide")
    if parent_panel:
        style = parent_panel.get("style", "")
        # If the panel is explicitly hidden, the error is not active
        if "display" in style and "none" in style:
            return None

    # Extract max attempts from the message if present
    # e.g. "Login will be suspended after 5 failed attempts"
    max_attempts = 5  # default
    attempts_match = re.search(r"(\d+)\s+failed\s+attempts?", msg_text)
    if attempts_match:
        max_attempts = int(attempts_match.group(1))

    return LoginError(
        message=msg_text,
        max_attempts=max_attempts,
    )
