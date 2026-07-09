from scraper.endpoints.base import BaseEndpoint
from scraper.parser.finance import parse_finance, FinanceResponse


class FinanceEndpoint(BaseEndpoint):

    PATH    = "/finance"
    REFERER = "https://izone.sunway.edu.my/"

    async def fetch(self) -> FinanceResponse:
        """
        Fetches and parses the izone finance page.

        GET /finance
        Referer: https://izone.sunway.edu.my/
        XPath:   /html/body/div/div[8]/div[3]/div/div/table
        """
        html = await self._get(self.PATH, referer=self.REFERER)
        return parse_finance(html)
