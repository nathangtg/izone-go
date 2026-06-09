from scraper.endpoints.base import BaseEndpoint
from scraper.parser.icheckin import (
    parse_checkin_history,
    parse_checkin_response,
    CheckinHistoryItem,
    CheckinResponse,
)


class CheckinEndpoint(BaseEndpoint):

    PATH    = "/icheckin"
    REFERER = "https://izone.sunway.edu.my"

    async def fetch_history(self) -> list[CheckinHistoryItem]:
        """
        Fetches and parses the izone check-in history table.

        GET /icheckin
        Referer: https://izone.sunway.edu.my
        Selector: #tab-icheckin .checkinbutton table
        """
        html = await self._get(self.PATH, referer=self.REFERER)
        return parse_checkin_history(html)

    async def checkin(self, client_post) -> CheckinResponse:
        """
        Submits a check-in POST and parses the modal response.

        POST /icheckin
        Referer: https://izone.sunway.edu.my
        Selector: #modal-icheckin .modal-body
        """
        html = await client_post
        return parse_checkin_response(html)
