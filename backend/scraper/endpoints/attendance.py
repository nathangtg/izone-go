from scraper.endpoints.base import BaseEndpoint
from scraper.parser.attendance import parse_attendance, AttendanceResponse


class AttendanceEndpoint(BaseEndpoint):

    PATH    = "/attendance"
    REFERER = "https://izone.sunway.edu.my/"

    async def fetch(self) -> AttendanceResponse:
        """
        Fetches and parses the izone attendance (absence records) page.

        GET /attendance
        Referer: https://izone.sunway.edu.my/
        XPath:   /html/body/div/div[8]/div[3]/div/div[2]/table
        """
        html = await self._get(self.PATH, referer=self.REFERER)
        return parse_attendance(html)
