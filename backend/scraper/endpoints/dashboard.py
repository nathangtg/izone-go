from scraper.endpoints.base import BaseEndpoint
from scraper.parser.profile import parse_profile, ProfileResponse


class ProfileEndpoint(BaseEndpoint):

    PATH    = "/dashboard"
    REFERER = "https://izone.sunway.edu.my/"

    async def fetch(self) -> ProfileResponse:
        """
        Fetches and parses the izone dashboard profile panel.

        GET /dashboard
        Referer: https://izone.sunway.edu.my/
        XPath:   /html/body/div/div[8]/div[2]/div[1]
        """
        html = await self._get(self.PATH, referer=self.REFERER)
        return parse_profile(html)