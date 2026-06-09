from scraper.endpoints.base import BaseEndpoint
from scraper.parser.timetable import parse_timetable, TimetableResponse
import httpx


class TimetableEndpoint(BaseEndpoint):

    PATH    = "/timetable"
    REFERER = "https://izone.sunway.edu.my/"

    async def fetch(self) -> TimetableResponse:
        """
        Fetches and parses the izone timetable page.

        GET /timetable
        Referer: https://izone.sunway.edu.my/
        """
        html = await self._get(self.PATH, referer=self.REFERER)
        return parse_timetable(html)