from .checkin import CheckinEndpoint
from .dashboard import ProfileEndpoint
from .timetable import TimetableEndpoint
from .exam_timetable import ExamTimetableEndpoint
from .exam_results import ExamResultsEndpoint
from .finance import FinanceEndpoint
from .attendance import AttendanceEndpoint

__all__ = ["CheckinEndpoint", "ProfileEndpoint", "TimetableEndpoint", "ExamTimetableEndpoint", "ExamResultsEndpoint", "FinanceEndpoint", "AttendanceEndpoint"]
