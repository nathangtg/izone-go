# API Reference

Base URL: `http://localhost:8000` (dev) / Docker: `http://izone-backend:8000`

All endpoints accept and return `application/json`.

**Authentication:** call `POST /auth/login` once to get a Bearer token, then pass it as `Authorization: Bearer <token>` on all subsequent requests. See [session-auth.md](session-auth.md) for how this works under the hood.

---

## Health check

### `GET /`

No authentication required.

**Response `200`**
```json
{ "status": "ok", "service": "izone-go" }
```

---

## Auth

### `POST /auth/login`

Login with iZone credentials. Returns a Bearer token that represents the authenticated session.

**Request body**
```json
{
  "username": "22099865",
  "password": "your_password"
}
```

**Response `200`**
```json
{
  "token": "izg_hq4BMnlIodH5FdDQhVgtM5pXPT78uyCd4Nijodpga4o",
  "token_type": "bearer"
}
```

Store the token in secure storage. It expires after 24 hours — when any protected endpoint returns `401`, re-login and replace the token.

**Response `401`**
```json
{ "detail": "Login failed — invalid session cookies" }
```

---

## Scraper endpoints

All endpoints below require:
```
Authorization: Bearer <token>
```

---

### `GET /profile`

Returns the authenticated student's profile.

**Response `200`**
```json
{
  "name": "NATHAN ALDYTH PRANANTA GINTING",
  "student_id": "22099865",
  "programme": "Bachelor of Software Engineering (Hons)",
  "programme_code": "481BSE2",
  "intake": "202504",
  "study_mode": "Full Time",
  "semester": "1",
  "semester_period": "April 2025 - August 2025",
  "photo_url": "https://izone.sunway.edu.my/..."
}
```

| Field | Type | Notes |
|-------|------|-------|
| `name` | string | Full name in uppercase |
| `student_id` | string | Numeric student ID |
| `programme` | string | Full programme name |
| `programme_code` | string | e.g. `481BSE2` |
| `intake` | string | `YYYYMM` format |
| `study_mode` | string | e.g. `Full Time` |
| `semester` | string | Current semester number |
| `semester_period` | string | Human-readable date range |
| `photo_url` | string \| null | Absolute URL to profile photo |

---

### `GET /timetable`

Returns the authenticated student's current week timetable.

**Response `200`**
```json
{
  "week": null,
  "classes": [
    {
      "day": "Monday",
      "date": "8 Jun 2026",
      "time": "08:30 - 10:30",
      "code": "PRJ3213 (L)",
      "subject": "CAPSTONE PROJECT 1",
      "grouping": "A",
      "venue": "Room 301",
      "lecturer": "Dr. Smith"
    }
  ]
}
```

| Field | Type | Notes |
|-------|------|-------|
| `week` | string \| null | Week label if present in the portal |
| `classes` | array | Empty array if no classes scheduled |
| `classes[].day` | string | Day name e.g. `Monday` |
| `classes[].date` | string | e.g. `8 Jun 2026` |
| `classes[].time` | string | `HH:MM - HH:MM` |
| `classes[].code` | string | Subject code + type e.g. `PRJ3213 (L)` |
| `classes[].subject` | string | Full subject name |
| `classes[].grouping` | string | Group label |
| `classes[].venue` | string | Room or location |
| `classes[].lecturer` | string | Lecturer name |

---

### `GET /checkin`

Returns the authenticated student's check-in history.

**Response `200`**
```json
[
  {
    "subject_code": "SWE3033",
    "class_type": "LECTURE",
    "group": "1",
    "session_time": "08-06-2026, 16:00",
    "checkin_time": "08-06-2026, 16:14"
  }
]
```

| Field | Type | Notes |
|-------|------|-------|
| `subject_code` | string | e.g. `SWE3033` |
| `class_type` | string | `LECTURE` \| `PRACTICAL` \| `TUTORIAL` \| `LAB` |
| `group` | string | e.g. `1`, `2A` |
| `session_time` | string | `DD-MM-YYYY, HH:MM` |
| `checkin_time` | string | `DD-MM-YYYY, HH:MM` |

---

### `POST /checkin/now`

Submit a check-in code.

**Request body**
```json
{ "checkin_code": "1234" }
```

**Response `200`**
```json
{
  "message": "Checkin successful.",
  "notification": {
    "status": "success",
    "message": "Checkin successful."
  }
}
```

| `notification.status` | Meaning |
|---|---|
| `success` | Check-in accepted |
| `error` | Invalid or expired code |
| `warning` | Check-in already recorded |
| `info` | Informational message |
| `unknown` | Unrecognised alert class |

`notification` is `null` if the portal returns no alert element.

---

### `GET /all`

Login once and return profile, timetable, and check-in history in a single response.

**Response `200`**
```json
{
  "profile": { ... },
  "timetable": { ... },
  "checkin": [ ... ]
}
```

The `profile`, `timetable`, and `checkin` fields match the shapes documented above.

---

## Error shape

All errors follow FastAPI's default format:

```json
{ "detail": "Human-readable error message" }
```

| Status | Condition |
|--------|-----------|
| `401` | Missing, expired, or invalid Bearer token |
| `502` | iZone returned unexpected HTML (portal may have changed) |

---

## Environment configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `BASE_URL` | `https://izone.sunway.edu.my` | iZone portal base URL |
| `REDIS_URL` | `redis://localhost:6379` | Redis connection string (use `redis://redis:6379` in Docker) |
| `SESSION_TTL` | `86400` | Bearer token TTL in seconds (24h) |
| `PING_INTERVAL_MINUTES` | `10` | Background session keep-alive interval |
| `IZONE_USERNAME` | — | Optional: pre-seeded credentials for tests |
| `IZONE_PASSWORD` | — | Optional: pre-seeded credentials for tests |
