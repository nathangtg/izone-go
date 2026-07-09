"""Tests for the login error HTML parser."""

from scraper.parser.login import parse_login_error, LoginError


FAILED_LOGIN_HTML = """
<html><body>
<div>
  <div class="panel panel-default izone-panel-default" id="initHide" style="display: block;">
    <div class="panel-body izone-panel-body">
      <script>$('#initHide').css("display","block");</script>
      <div style="font-size:11px;color:#FF3333" id="msg">Invalid Student ID or Password. Login will be suspended after 5 failed attempts (DO NOT USE SAVED PASSWORD).</div>
      <noscript>
        <span style="font-size:11px;color:#FF3333" id="msg">You need to have JavaScript enabled in your browser!</span>
      </noscript>
    </div>
  </div>
</div>
</body></html>
"""


SUCCESSFUL_LOGIN_HTML = """
<html><body>
<div>
  <div id="panel-dashboard-profile">
    <div class="panel-heading">JOHN DOE (12345678)</div>
  </div>
</div>
</body></html>
"""


HIDDEN_PANEL_HTML = """
<html><body>
<div>
  <div class="panel panel-default izone-panel-default" id="initHide" style="display: none;">
    <div class="panel-body izone-panel-body">
      <div style="font-size:11px;color:#FF3333" id="msg"></div>
    </div>
  </div>
</div>
</body></html>
"""


def test_detects_failed_login():
    result = parse_login_error(FAILED_LOGIN_HTML)
    assert result is not None
    assert isinstance(result, LoginError)


def test_extracts_error_message():
    result = parse_login_error(FAILED_LOGIN_HTML)
    assert "Invalid Student ID or Password" in result.message


def test_extracts_max_attempts():
    result = parse_login_error(FAILED_LOGIN_HTML)
    assert result.max_attempts == 5


def test_includes_lockout_warning():
    result = parse_login_error(FAILED_LOGIN_HTML)
    assert "5 failed attempts" in result.message


def test_successful_login_returns_none():
    result = parse_login_error(SUCCESSFUL_LOGIN_HTML)
    assert result is None


def test_empty_html_returns_none():
    result = parse_login_error("<html><body></body></html>")
    assert result is None


def test_hidden_panel_with_empty_msg_returns_none():
    """When #initHide has display:none and #msg is empty, no error."""
    result = parse_login_error(HIDDEN_PANEL_HTML)
    assert result is None


def test_custom_attempt_count():
    """Test extracting a different attempt count from the message."""
    html = """
    <html><body>
    <div id="initHide" style="display: block;">
      <div class="panel-body">
        <div id="msg">Login will be suspended after 3 failed attempts.</div>
      </div>
    </div>
    </body></html>
    """
    result = parse_login_error(html)
    assert result is not None
    assert result.max_attempts == 3


def test_msg_without_attempt_count_defaults_to_five():
    """If the message doesn't mention attempts, default to 5."""
    html = """
    <html><body>
    <div id="initHide" style="display: block;">
      <div class="panel-body">
        <div id="msg">Invalid credentials.</div>
      </div>
    </div>
    </body></html>
    """
    result = parse_login_error(html)
    assert result is not None
    assert result.max_attempts == 5
    assert result.message == "Invalid credentials."
