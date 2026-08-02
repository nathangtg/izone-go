# iZone Exam Results Scraper — Implementation Spec

## 1. Overview
This module logs into the Sunway iZone student portal, iterates through a student's available semesters, submits the semester-selection form, and parses the resulting HTML table into structured exam result data.

## 2. Authentication

- Reuse the existing JWT-based session mechanism already implemented elsewhere in the project (the same helper/client used for other iZone endpoints) — do not build a separate auth path.
- The JWT must be attached to every request in this flow (cookie or header, matching however the existing client does it).
- If auth fails (401/redirect to login page), surface a distinct `AuthenticationError` rather than silently returning an empty result set — this matters because an empty results table is a *valid* response (see §5.3) and must not be confused with a failed login.

## 3. Step 1 — Fetch the Results Page

- **Endpoint:** `GET https://izone.sunway.edu.my/result`
- Response is an HTML page containing:
  1. A `<select>` dropdown listing all semesters the student has ever been enrolled in (see §4).
  2. A results table for whichever semester is currently selected/default (see §5).

## 4. Step 2 — Discover Available Semesters

- **XPath:** `/html/body/div/div[8]/div[3]/div`
- Structure to parse:

```html
<select name="student_course_result" onchange="javascript:$('#select_form').submit();">
  <option value="SUNUNI|481BSE2|Bachelor of Software Engineering (Hons)|202504|Full Time|7|04-MAY-2026|28-AUG-2026|DSCCR">
    481BSE2 (Full Time) | 202504 Semester 7
  </option>
  ...
</select>
```

- Each `<option>` value is a **pipe-delimited (`|`) composite key** with 9 fields, in order:

| # | Field | Example | Notes |
|---|-------|---------|-------|
| 1 | Institution code | `SUNUNI` / `SUNCOL` | University vs College |
| 2 | Program code | `481BSE2` | |
| 3 | Program name | `Bachelor of Software Engineering (Hons)` | Human-readable, contains spaces/parens |
| 4 | Intake code | `202504` | |
| 5 | Study mode | `Full Time` | |
| 6 | Semester number | `4` | Integer |
| 7 | Semester start date | `28-APR-2025` | Format `DD-MON-YYYY` |
| 8 | Semester end date | `22-AUG-2025` | Format `DD-MON-YYYY` |
| 9 | Grading scheme code | `DSCCR` / `DIIT` | Ties to the "Grading Scheme" column later |

- **Implementation notes:**
  - Parse *all* `<option>` elements, not just the one marked `selected`. A student may have multiple programs (e.g. the sample shows both a Diploma `SUNCOL|DIIT|...` and a Bachelor's `SUNUNI|481BSE2|...` under one account — handle multiple program histories, not just one).
  - The visible `<option>` text (`"481BSE2 (Full Time) | 202504 Semester 4"`) is a display label only — always parse the underlying `value` attribute, never the text, for the actual query key.
  - Store the raw `value` string verbatim; it must be sent back unmodified as the form payload.

## 5. Step 3 — Submit Semester Selection & Fetch Results

### 5.1 Request

- **Method:** `POST`
- **Endpoint:** same URL, `https://izone.sunway.edu.my/result` (form has empty `action=""`, so it posts back to itself)
- **Content-Type:** `application/x-www-form-urlencoded`
- **Body params:**
  - `form_action` = `submitted` (static, hidden field, always this literal value)
  - `student_course_result` = the raw option `value` string from §4, URL-encoded

  Example encoded body:
  ```
  form_action=submitted&student_course_result=SUNUNI%7C481BSE2%7CBachelor+of+Software+Engineering+%28Hons%29%7C202504%7CFull+Time%7C4%7C28-APR-2025%7C22-AUG-2025%7CDSCCR
  ```
  - Note the encoding conventions: `|` → `%7C`, spaces → `+`, `(` `)` → `%28` `%29`. Use a standard `application/x-www-form-urlencoded` encoder rather than hand-rolling this — get it from the library, don't hardcode escape sequences.
- **Loop:** to retrieve full academic history, repeat this POST once per semester option discovered in §4.

### 5.2 Response — Results Table (has data)

- **XPath:** `/html/body/div/div[8]/div[5]/div/div[2]/table`
- Table structure, per row (`<tr>` in `<tbody>`):

| Column | Selector detail | Type | Notes |
|---|---|---|---|
| Subject Code | 1st `<td>` | string | e.g. `BAA1034` |
| Subject Title | 2nd `<td>` | string | e.g. `Principles of Business Analytics` |
| Credit Hours | 3rd `<td>` | integer | |
| Marks (nested table) | 4th `<td>` contains an **inner** `<table class="table_examResult">` with its own rows | see below | |
| Total (%) | 5th `<td>` | integer or blank | blank when subject is still in progress |
| Grade | 6th `<td>` | string enum | see grade values below |
| Grading Scheme | 7th `<td>` (`class="no-print"`) | string | e.g. `CGPA UG` — matches field #9 from the semester key |

- **Nested marks table** (inside the 4th `<td>`) has two rows:
  - `CONTINUOUS ASSESSMENT` — value like `41.00 / 50`
  - `FINAL ASSESSMENT` — value like `31.25 / 50`
  - Parse as `{ label: string, scored: float | null, max: float }`. When ungraded, the numerator is blank (just whitespace before the `/`), e.g. `  / 50` → `scored: null, max: 50`.

- **Grade field enum — handle all of these explicitly:**
  - Letter grades: `A+`, `A`, `A-`, `B`, `B-`, `C+`, `C`, etc. (course completed and graded)
  - `EX` — **"Exempted/Exam pending"** — means the subject is currently in progress / not yet graded this semester. When grade is `EX`, expect `Total (%)` to be blank and both nested marks rows to have blank numerators. Do not treat `EX` as an error or as a real grade — flag it as "in progress" in the parsed output.

- **Row parity classes** (`even_cls yaha` / `odd_cls yaha`) are purely presentational — ignore them, don't rely on them for parsing logic.

### 5.3 Response — No Results Published (edge case, must handle explicitly)

- Same table container and XPath as above, but the `<tbody>` contains a single row instead of subject rows:
  ```html
  <tbody><tr class="yaha">
    <td class="alert alert-danger" colspan="7"></td>
  </tr></tbody>
  ```
- This is a **valid, successful response** — not an error. It means results simply haven't been published for that semester yet.
- Detection logic: if the `<tbody>` has exactly one `<tr>` and that row's single `<td>` has `class="alert alert-danger"` and `colspan="7"`, classify the semester as `NO_RESULTS_PUBLISHED` and return an empty results array for it (don't throw, don't retry, don't confuse with auth failure).

## 6. Suggested Output Schema

```json
{
  "semester_key": "SUNUNI|481BSE2|Bachelor of Software Engineering (Hons)|202504|Full Time|4|28-APR-2025|22-AUG-2025|DSCCR",
  "institution_code": "SUNUNI",
  "program_code": "481BSE2",
  "program_name": "Bachelor of Software Engineering (Hons)",
  "intake_code": "202504",
  "study_mode": "Full Time",
  "semester_number": 4,
  "start_date": "2025-04-28",
  "end_date": "2025-08-22",
  "grading_scheme": "DSCCR",
  "status": "RESULTS_AVAILABLE",
  "subjects": [
    {
      "code": "CSC2103",
      "title": "Data Structures & Algorithms",
      "credit_hours": 4,
      "continuous_assessment": { "scored": 47.58, "max": 50 },
      "final_assessment": { "scored": 41.00, "max": 50 },
      "total_percent": 89,
      "grade": "A+",
      "in_progress": false
    },
    {
      "code": "CSC1024",
      "title": "Programming Principles",
      "credit_hours": 4,
      "continuous_assessment": { "scored": null, "max": 50 },
      "final_assessment": { "scored": null, "max": 50 },
      "total_percent": null,
      "grade": "EX",
      "in_progress": true
    }
  ]
}
```

For the no-results case, set `"status": "NO_RESULTS_PUBLISHED"` and `"subjects": []`.

## 7. Error / Retry Considerations

- **Rate limiting / politeness:** this loops one POST per semester — add a small delay between requests rather than firing them concurrently, to avoid hammering the university's server.
- **Date parsing:** `DD-MON-YYYY` (e.g. `28-APR-2025`) — use a locale-safe parser (month is a 3-letter English abbreviation), not a naive split.
- **Whitespace:** raw scraped cell text will have significant leading/trailing whitespace and `&nbsp;` — trim and normalize before storing.
- **Schema drift:** wrap the XPath lookups in a check that fails loudly (not silently returns empty) if the expected container elements are missing — this indicates the portal's HTML structure changed, not that there's no data.
- **Multiple programs per account:** don't assume one program history; a student can have entries under both `SUNUNI` and `SUNCOL` institution codes (diploma + bachelor's, as in the sample).

---
