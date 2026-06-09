from scraper.endpoints.base import BaseEndpoint
from scraper.parser.icheckin import (
    parse_checkin_history,
    parse_checkin_response,
    CheckinHistoryItem,
    CheckinResponse,
)


class CheckinEndpoint(BaseEndpoint):

    PATH         = "/icheckin"
    CHECKIN_PATH = "/icheckin/iCheckinNowWithCode"
    REFERER      = "https://izone.sunway.edu.my/icheckin"

    async def fetch_history(self) -> list[CheckinHistoryItem]:
        """
        Fetches and parses the izone check-in history table.

        GET /icheckin
        Referer: https://izone.sunway.edu.my/icheckin
        Selector: #tab-icheckin .checkinbutton table
        """
        html = await self._get(self.PATH, referer=self.REFERER)
        return parse_checkin_history(html)

    async def checkin(self, checkin_code: str) -> CheckinResponse:
        """
        Submits a check-in code and parses the modal response.

        POST /icheckin/iCheckinNowWithCode
        Content-Type: application/x-www-form-urlencoded
        Body: checkin_code=<value>
        Referer: https://izone.sunway.edu.my/icheckin
        Selector: #modal-icheckin .modal-body
        """
        html = await self._post(
            self.CHECKIN_PATH,
            data={"checkin_code": checkin_code},
            referer=self.REFERER,
        )
        return parse_checkin_response(html)
