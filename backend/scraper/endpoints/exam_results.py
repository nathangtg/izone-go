import asyncio

from scraper.endpoints.base import BaseEndpoint
from scraper.parser.exam_results import (
    parse_semester_options,
    parse_exam_results,
    find_default_semester_key,
    ExamResultsResponse,
    SemesterResult,
    SemesterInfo,
)


class ExamResultsEndpoint(BaseEndpoint):

    PATH    = "/result"
    REFERER = "https://izone.sunway.edu.my/"

    async def fetch_all_results(self) -> ExamResultsResponse:
        """
        Fetch exam results for all semesters.

        1. GET /result to get the initial page with semester dropdown
        2. Parse semester options and the default semester's results
        3. POST for each remaining semester to fetch its results
        4. Return all results in a single ExamResultsResponse

        Includes a 0.3s delay between POSTs for rate-limit politeness.
        """
        # Step 1: GET the initial results page
        html = await self._get(self.PATH, referer=self.REFERER)

        # Step 2: Parse all available semester options
        semester_options = parse_semester_options(html)

        # Step 3: Parse results from the initial page (default semester)
        default_status, default_subjects, default_report_url = parse_exam_results(html)

        # Step 4: Identify which semester the initial page corresponds to
        default_key = find_default_semester_key(html)
        default_semester: SemesterInfo | None = None

        if default_key:
            for opt in semester_options:
                if opt.semester_key == default_key:
                    default_semester = opt
                    break

        # If no selected option found, fall back to first
        if default_semester is None and semester_options:
            default_semester = semester_options[0]

        # Collect all semester results
        all_semesters: list[SemesterResult] = []

        if default_semester is not None:
            all_semesters.append(SemesterResult(
                semester=default_semester,
                status=default_status,
                subjects=default_subjects,
                progress_report_url=default_report_url,
            ))

        # Step 5-7: Loop through remaining semesters with rate limiting
        remaining = [
            opt for opt in semester_options
            if opt.semester_key != (default_semester.semester_key if default_semester else "")
        ]

        for i, semester in enumerate(remaining):
            if i > 0:
                await asyncio.sleep(0.3)

            post_html = await self._post(
                self.PATH,
                data={
                    "form_action": "submitted",
                    "student_course_result": semester.semester_key,
                },
                referer=self.REFERER,
            )

            status, subjects, report_url = parse_exam_results(post_html)

            all_semesters.append(SemesterResult(
                semester=semester,
                status=status,
                subjects=subjects,
                progress_report_url=report_url,
            ))

        # Step 8: Return the final response
        return ExamResultsResponse(semesters=all_semesters)

    async def download_progress_report(self, url: str) -> bytes:
        """
        Download the progress report PDF file from the given progress_report_url.

        GET /result/download_progress_report/{token}/{intake_code}
        Referer: https://izone.sunway.edu.my/result
        """
        from scraper.endpoints.base import SessionExpiredException
        from scraper.httpc.client import is_session_alive

        headers = {"Referer": f"{self.REFERER}result"}
        response = await self.client.get(url, headers=headers)
        response.raise_for_status()

        if not is_session_alive(response):
            raise SessionExpiredException("Session expired while downloading progress report")

        return response.content

