# Architecture

izone-go is a monorepo with two independent layers: a Python backend that scrapes the iZone student portal, and a Flutter mobile client that consumes it.

## Repository layout

```
izone-go/
├── backend/               # FastAPI scraper service
│   ├── app/               # HTTP layer (routes, service, models, config)
│   │   ├── api/           # Route handlers and service orchestration
│   │   ├── core/          # Config (pydantic-settings) and Redis client
│   │   └── models/        # Pydantic request/response models
│   ├── scraper/           # iZone scraping logic
│   │   ├── auth/          # Login flow and session cookie management
│   │   ├── endpoints/     # Per-page endpoint classes (dashboard, timetable)
│   │   ├── httpc/         # httpx client factory and cookie helpers
│   │   └── parser/        # HTML parsers (BeautifulSoup + lxml)
│   ├── agents/            # AI agent integrations (planned)
│   └── test/              # pytest integration tests
├── mobile_interface/      # Flutter app (iOS, Android, Web)
├── .github/workflows/     # CI — backend tests, Docker build, Flutter
└── docker-compose.yml     # Backend + Redis stack
```

## Backend service

### Runtime stack

| Component | Technology |
|-----------|------------|
| Web framework | FastAPI + Uvicorn |
| HTTP client | httpx (async) |
| HTML parsing | BeautifulSoup4 + lxml |
| Session cache | Redis 7 |
| Config | pydantic-settings (.env) |
| Python | 3.12+ |

### Request flow

```
Mobile client
    │
    │  POST /profile  (username + password)
    ▼
FastAPI router  (app/api/routes.py)
    │
    ▼
Service layer   (app/api/service.py)
    │
    ├── 1. build_client()         — creates httpx.AsyncClient with base headers
    │
    ├── 2. _authenticate()        — GET /login → scrape __ncforminfo CSRF token
    │                               POST /login with credentials + token
    │                               extract_cookies() → validate BNES_* cookies
    │
    ├── 3. ProfileEndpoint.fetch()
    │       └── GET /dashboard → parse_profile() → ProfileResponse
    │
    └── 4. Return JSON to client
```

For the `/all` endpoint, steps 3–4 run sequentially within a single authenticated session — one login, two page fetches.

### Scraper internals

**`httpc/client.py`** — Client factory. Attaches `BASE_HEADERS`, sets `base_url = https://izone.sunway.edu.my`, follows redirects. `is_session_alive()` detects silent redirects to `/login` by inspecting the final response URL after httpx resolves the redirect chain.

**`auth/session.py`** — Redis-backed session store. Cookies are stored as JSON under the key `session:{username}` with a 24-hour TTL (configurable via `SESSION_TTL`). `is_valid()` checks that both `BNES_ci_session` and `BNES_PHPSESSID` are non-null.

**`endpoints/base.py`** — `BaseEndpoint._get()` wraps every page fetch: raises `SessionExpiredException` if the session is dead, raises `httpx.HTTPStatusError` on non-2xx.

**`parser/profile.py`** — Targets `#panel-dashboard-profile`. Extracts name and student ID from the panel heading with a regex, then iterates `dl.dl-horizontal` dt/dd pairs into a dict. Programme name and code are split from a single field like `"Bachelor of Software Engineering (Hons) (481BSE2)"`.

**`parser/timetable.py`** — Targets `#table-timetable`. Each `<tr>` holds a day header in `<th>` and up to two class slots in `<td>`. Empty or `colspan` cells (free periods) are skipped. Subject code and name are split on the first ` - ` in the bold subject tag.

### Session lifecycle

```
Login request
    │
    ├── Authenticate against iZone
    ├── extract_cookies() → {BNES_ci_session, BNES_PHPSESSID}
    ├── is_valid() → True
    └── save_session(username, cookies)  →  Redis  (TTL: 24h)

Subsequent requests
    ├── session_exists(username) → load_session() → inject_cookies()
    └── After scrape → refresh_session()  (resets TTL, captures rotated cookies)

Session expiry / logout
    └── delete_session(username)  →  Redis DEL
```

### Infrastructure

`docker-compose.yml` defines two services on the `izone-network` bridge:

- **`izone-backend`** — built from `backend/Dockerfile`, port 8000, waits for Redis healthcheck before starting.
- **`izone-redis`** — `redis:7-alpine`, port 6379, persistent volume `redis-data`.

## Mobile interface

Flutter project targeting iOS, Android, Web, macOS, Linux, and Windows. Currently in early development with a single entry point at `mobile_interface/lib/main.dart`.

## CI/CD

| Workflow | Trigger | What it does |
|----------|---------|-------------|
| `backend-tests.yml` | push / PR | Runs pytest suite |
| `docker.yml` | push / PR | Builds Docker image |
| `flutter.yml` | push / PR | Builds Flutter app |
