<![CDATA[<div align="center">

# 🎓 iZone

**A streamlined mobile experience for Sunway University students**

[![MIT License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Python 3.12+](https://img.shields.io/badge/Python-3.12+-3776AB.svg?logo=python&logoColor=white)](https://www.python.org/)
[![Flutter 3.12+](https://img.shields.io/badge/Flutter-3.12+-02569B.svg?logo=flutter&logoColor=white)](https://flutter.dev/)
[![FastAPI](https://img.shields.io/badge/FastAPI-009688.svg?logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com/)
[![Redis](https://img.shields.io/badge/Redis-DC382D.svg?logo=redis&logoColor=white)](https://redis.io/)
[![Docker](https://img.shields.io/badge/Docker-2496ED.svg?logo=docker&logoColor=white)](https://www.docker.com/)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

[Features](#-features) · [Quick Start](#-quick-start) · [Architecture](#-architecture) · [API Docs](#-api-documentation) · [Contributing](#-contributing) · [License](#-license)

</div>

---

## 🚀 What is iZone?

**iZone** is a mobile-first platform built for **Sunway University** students who are tired of the cluttered and slow Sunway iZone web portal. We've rebuilt the most essential campus features into a clean, fast, and secure mobile app — so you can get what you need in seconds, not minutes.

Whether you're rushing to check your next class, syncing your timetable to your calendar, or keeping track of assignments, iZone has you covered.

### The Problem

Sunway iZone is:
- Slow and cluttered with way too many clicks for simple actions
- Tedious login process especially when you're in a rush
- Way too many navigations for such a simple act
- Could be more useful

### Our Solution

iZone delivers:
- **Instant access** to the features you actually use
- **Calendar syncing** — your timetable, right in your phone's calendar
- **AI-powered reminders** — never miss an assignment deadline again
- **Active attendance tracking** — stay on top of your attendance
- **Productivity tools** — built specifically for Sunway students

---

## ✨ Features

| Feature | Status | Description |
|---------|--------|-------------|
| **Dashboard** | 🔜 Planned | Quick overview of your student info |
| **Timetable** | 🔜 Planned | View and sync your class schedule |
| **Profile** | 🔜 Planned | Access your student profile data |
| **Secure Auth** | 🔜 Planned | Session-based authentication with iZone |
| **Redis Caching** | 🔜 Planned | Lightning-fast data retrieval |
| **Mobile App** | 🔜 Planned | Flutter-based cross-platform app |
| **Calendar Sync** | 🔜 Planned | Export timetable to device calendar |
| **AI Reminders** | 🔜 Planned | Smart assignment & deadline reminders |
| **Attendance** | 🔜 Planned | Track and monitor class attendance |
| **Productivity** | 🔜 Planned | Study tools & productivity booster |

---

## 🏗 Architecture

```
izone-go/
├── backend/                 # Python FastAPI backend
│   ├── app/                 # Application core
│   │   ├── api/             # REST API routes & services
│   │   ├── core/            # Configuration & Redis setup
│   │   └── models/          # Pydantic data models
│   ├── scraper/             # Sunway iZone web scraper
│   │   ├── auth/            # Authentication & session management
│   │   ├── endpoints/       # Scraper endpoint handlers
│   │   ├── httpc/           # HTTP client & header utilities
│   │   └── parser/          # HTML response parsers
│   └── test/                # Backend test suite
├── mobile_interface/        # Flutter mobile application
│   ├── lib/                 # Dart source code
│   ├── android/             # Android platform configuration
│   ├── ios/                 # iOS platform configuration
│   └── test/                # Widget & integration tests
├── docker-compose.yml       # Docker orchestration
└── MSIA_OpenAPI_Spec.json   # OpenAPI specification
```

### How It Works

```mermaid
graph LR
    A[📱 Flutter App] -->|REST API| B[⚡ FastAPI Backend]
    B -->|Scrapes| C[🌐 Sunway iZone]
    B -->|Caches| D[🗄️ Redis]
    B -->|Schedules| E[⏰ APScheduler]
```

1. **Flutter App** sends requests to the FastAPI backend
2. **FastAPI Backend** authenticates with Sunway iZone using secure session management
3. **Scraper** fetches and parses data from the iZone web portal
4. **Redis** caches responses for blazing-fast subsequent requests
5. **APScheduler** handles periodic data refresh tasks

---

## 🚀 Quick Start

### Prerequisites

| Tool | Version | Installation |
|------|---------|--------------|
| Python | >= 3.12 | [python.org](https://www.python.org/) |
| uv | Latest | [docs.astral.sh/uv](https://docs.astral.sh/uv/getting-started/installation/) |
| Flutter | >= 3.12.1 | [flutter.dev](https://docs.flutter.dev/get-started/install) |
| Docker | Latest | [docker.com](https://www.docker.com/get-started/) |
| Redis | >= 7.0 | [redis.io](https://redis.io/docs/getting-started/) |

### Option 1: Docker (Recommended)

```bash
# Clone the repository
git clone https://github.com/nathangtg/izone-go.git
cd izone-go

# Configure environment
cp .env.example backend/.env
# Edit backend/.env with your Sunway iZone credentials

# Start all services
docker compose up -d

# Verify the backend is running
curl http://localhost:8000
# → {"status": "ok", "service": "izone-scraper"}
```

### Option 2: Manual Setup

#### Backend

```bash
cd backend

# Create and configure environment variables
cp ../.env.example .env
# Edit .env with your Sunway iZone credentials

# Install dependencies with uv
uv sync

# Start Redis (if not running)
redis-server --daemonize yes

# Run the development server
uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

#### Mobile App

```bash
cd mobile_interface

# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run
```

---

## 📖 API Documentation

Once the backend is running, interactive API docs are available at:

| Documentation | URL |
|---------------|-----|
| **Swagger UI** | [http://localhost:8000/docs](http://localhost:8000/docs) |
| **ReDoc** | [http://localhost:8000/redoc](http://localhost:8000/redoc) |
| **OpenAPI Spec** | [http://localhost:8000/openapi.json](http://localhost:8000/openapi.json) |

### Key Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/` | Health check |
| `POST` | `/api/login` | Authenticate with iZone |
| `GET` | `/api/dashboard` | Fetch student dashboard |
| `GET` | `/api/timetable` | Fetch class timetable |
| `GET` | `/api/profile` | Fetch student profile |

> 📄 A complete OpenAPI specification is available in [`MSIA_OpenAPI_Spec.json`](MSIA_OpenAPI_Spec.json)

---

## 🧪 Testing

### Backend Tests

```bash
cd backend

# Run all tests
uv run pytest

# Run with verbose output
uv run pytest -v

# Run with coverage report
uv run pytest --cov=app --cov=scraper
```

### Mobile Tests

```bash
cd mobile_interface

# Run all widget tests
flutter test

# Run with coverage
flutter test --coverage

# Analyze code for issues
flutter analyze
```

---

## 🛡️ Security

- **Credentials are never stored in the repository** — use `.env` files (gitignored)
- **Session-based auth** — secure session management with Sunway iZone
- **No plaintext secrets** — all sensitive data is loaded from environment variables

Found a security vulnerability? Please read our [Security Policy](SECURITY.md) for responsible disclosure guidelines.

---

## 🤝 Contributing

We welcome contributions from the Sunway community and beyond! Whether it's a bug fix, new feature, or documentation improvement — every contribution counts.

1. Read the [Contributing Guide](CONTRIBUTING.md)
2. Check the [Code of Conduct](CODE_OF_CONDUCT.md)
3. Browse [open issues](https://github.com/nathangtg/izone-go/issues) or create a new one
4. Submit a pull request

> See [AUTHORS.md](AUTHORS.md) for the list of contributors.

---

## 📋 Environment Variables

| Variable | Description | Required | Default |
|----------|-------------|----------|---------|
| `IZONE_USERNAME` | Your Sunway student ID | ✅ | — |
| `IZONE_PASSWORD` | Your Sunway iZone password | ✅ | — |
| `REDIS_HOST` | Redis server hostname | ❌ | `localhost` |
| `REDIS_PORT` | Redis server port | ❌ | `6379` |
| `REDIS_PASSWORD` | Redis password | ❌ | — |
| `REDIS_DB` | Redis database number | ❌ | `0` |
| `API_HOST` | Backend API host | ❌ | `0.0.0.0` |
| `API_PORT` | Backend API port | ❌ | `8000` |
| `DEBUG` | Enable debug mode | ❌ | `true` |

> See [`.env.example`](.env.example) for a complete template.

---

## 🗺️ Roadmap

- [x] Core scraper with authentication
- [x] Dashboard, timetable, and profile endpoints
- [x] Redis caching layer
- [x] Docker containerization
- [ ] Flutter mobile app UI implementation
- [ ] Calendar sync (export to Google Calendar / Apple Calendar)
- [ ] AI-powered assignment & deadline reminders
- [ ] Active attendance tracking
- [ ] Productivity tools & study features
- [ ] Push notifications
- [ ] Offline mode with local caching

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- **Sunway University** — for the campus ecosystem that inspired this project
- **FastAPI** — for the blazing-fast Python web framework
- **Flutter** — for enabling beautiful cross-platform mobile development
- **Open Source Community** — for the tools and libraries that make this possible

---

<div align="center">

**Built with ❤️ by Sunway students, for Sunway students**

[⬆ Back to Top](#-izone)

</div>
]]>
