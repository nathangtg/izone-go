# API Reference

Base URL: `http://localhost:8000` (dev) / Docker: `http://izone-backend:8000`

All endpoints accept and return `application/json`. Every endpoint requires the student's iZone credentials in the request body — there is no separate session/token flow at the API level.

---

## Health check

### `GET /`

Returns service status. No authentication required.

**Response `200`**
```json
{
  "status": "ok",
  "service": "izone-scraper"
}
```

---

## Authentication

### `POST /login`

Verifies that the provided credentials produce a valid iZone session. Does not return any student data.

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
  "status": "ok",
  "message": "Login successful"
}
```

**Response `401`**
```json
{
  "detail": "Invalid credentials"
}
```

---

## Student data

### `POST /profile`

Returns the student's profile parsed from the iZone dashboard.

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

**Error responses**

| Status | Condition |
|--------|-----------|
| `401` | Credentials rejected by iZone |
| `502` | iZone returned unexpected HTML (portal change) |

---

### `POST /timetable`

Returns the student's current week timetable.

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

**Error responses**

| Status | Condition |
|--------|-----------|
| `401` | Credentials rejected by iZone |
| `502` | iZone returned unexpected HTML (portal change) |

---

### `POST /all`

Logs in once and returns both profile and timetable in a single response.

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
  "profile": { ... },
  "timetable": { ... }
}
```

The `profile` and `timetable` fields match the shapes documented in `POST /profile` and `POST /timetable` respectively.

**Error responses**

| Status | Condition |
|--------|-----------|
| `401` | Credentials rejected by iZone |
| `502` | iZone returned unexpected HTML (portal change) |

---

## Error shape

All errors follow FastAPI's default format:

```json
{
  "detail": "Human-readable error message"
}
```

---

## Environment configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `BASE_URL` | `https://izone.sunway.edu.my` | iZone portal base URL |
| `REDIS_URL` | `redis://localhost:6379` | Redis connection string |
| `SESSION_TTL` | `86400` | Session cookie TTL in seconds (24h) |
| `PING_INTERVAL_MINUTES` | `10` | Background session keep-alive interval |
| `IZONE_USERNAME` | — | Optional: pre-seeded credentials |
| `IZONE_PASSWORD` | — | Optional: pre-seeded credentials |
