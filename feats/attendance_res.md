# iZone Attendance Scraper — Implementation Spec (Final)

## 1. Endpoint

- **Method:** `GET`
- **URL:** `https://izone.sunway.edu.my/attendance`
- Reuses the same JWT-based auth session from the exam results spec — no changes.
- **No semester dropdown, no POST payload, no pagination.** A single `GET` returns the complete record. This is simpler than the exam results flow — don't build a semester-loop for this one.

## 2. Semantics (confirmed)

- **This table only contains absence records.** A row appearing here means the student was marked absent for that specific class session. There is no "present" row to filter out — every row returned *is* an absence.
- Practical implication: the `Reason` column being empty doesn't mean "present" — it means "absent, no reason logged/provided." Downstream code (e.g. an attendance-summary or alert feature) should treat row count per subject as an **absence count**, not a mixed attendance log.

## 3. Table Location & Structure

- **XPath:** `/html/body/div/div[8]/div[3]/div/div[2]/table`

```html
<table class="table table-bordered">
  <tbody>
    <tr class="izoneThead">
      <th class="tableHeader_bg">Subject Code</th>
      <th class="tableHeader_bg">Description</th>
      <th class="tableHeader_bg">Class Type</th>
      <th class="tableHeader_bg">Group</th>
      <th class="tableHeader_bg">Date</th>
      <th class="tableHeader_bg">Session</th>
      <th class="tableHeader_bg">Reason</th>
    </tr>
    <tr class="odd_cls">
      <td>SWE3033</td><td>SOFTWARE PROCESSES</td><td>P</td><td>3</td>
      <td>29-JUL-26</td><td>10:00 AM</td><td></td>
    </tr>
    ...
  </tbody>
</table>
```

- Header row (`class="izoneThead"`) lives inside `<tbody>` — skip it by index (row 0) or by matching that class, don't rely on `<thead>`/`<tbody>` separation.
- `odd_cls` / `even_cls` on rows — presentational only, ignore.

## 4. Column Definitions

| Column | Type | Notes |
|---|---|---|
| Subject Code | string | e.g. `SWE3033` |
| Description | string | ALL CAPS in source |
| Class Type | **string, free-form** | No enum/validation — Sunway may introduce new types beyond the observed `P` / `L`. Store as-is, pass through untouched. |
| Group | integer | Parse from string |
| Date | string, `DD-MON-YY` (2-digit year) | Different format from exam results (`DD-MON-YYYY`) — use a separate date parser/format string for this scraper, don't share the one from the exam results module |
| Session | string, `HH:MM AM/PM` | Class start time |
| Reason | string or empty | Empty = no reason provided for this absence, not "not absent" |

## 5. Output Schema

```json
{
  "subject_code": "SWE3033",
  "description": "SOFTWARE PROCESSES",
  "class_type": "P",
  "group": 3,
  "date": "2026-07-29",
  "session": "10:00 AM",
  "reason": null
}
```

Full response: flat array of absence-row objects, most recent first (per the sample ordering).

## 6. Edge Cases / Notes for the Implementer

- **Empty table / zero absences:** if the student has no recorded absences, expect either an empty `<tbody>` (aside from the header row) or a "no records" placeholder row similar to the exam results page's `alert-danger` pattern (§5.3 in the prior spec) — verify against a real zero-absence account before assuming which. Don't hardcode an assumption; check both an empty `<tbody>` case and a possible placeholder-row case in the parser.
- **`Reason` field:** normalize empty string / whitespace-only cells to `null` rather than `""`, so downstream consumers can distinguish "no reason given" cleanly from an unset field.
- **No pagination, no filters:** confirm this holds for accounts with a long absence history too (e.g. multiple years) — if the portal silently caps results, that would only surface with a heavy user, worth a spot-check but not blocking implementation.

## 7. Relationship to Exam Results Module

These two scrapers should stay independent (different endpoints, different auth flow needs — none here, but exam results needs per-semester POSTs). If you want a unified "student record" aggregator later, it can just call both and merge under `subject_code`, since that field is common to both tables.

---
