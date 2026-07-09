from scraper.endpoints.base import BaseEndpoint
from scraper.parser.exam_timetable import parse_exam_timetable, ExamTimetableResponse


class ExamTimetableEndpoint(BaseEndpoint):

    PATH    = "/exam_timetable"
    REFERER = "https://izone.sunway.edu.my/"

    async def fetch(self) -> ExamTimetableResponse:
        """
        Fetches and parses the izone exam timetable page.

        GET /exam_timetable
        Referer: https://izone.sunway.edu.my/
        XPath:   /html/body/div/div[8]/div[6]/div/div[3]
        """
        html = await self._get(self.PATH, referer=self.REFERER)
        return parse_exam_timetable(html)
