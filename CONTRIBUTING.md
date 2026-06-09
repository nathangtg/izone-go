# Contributing to iZone

Thank you for your interest in contributing to **iZone**! This guide will help you get started.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Development Setup](#development-setup)
- [Making Changes](#making-changes)
- [Coding Standards](#coding-standards)
- [Commit Convention](#commit-convention)
- [Pull Request Process](#pull-request-process)
- [Reporting Issues](#reporting-issues)

## Code of Conduct

This project follows the [Contributor Covenant Code of Conduct](CODE_OF_CONDUCT.md). By participating, you agree to uphold this code. Please report unacceptable behavior to [nathanginting2007@gmail.com](mailto:nathanginting2007@gmail.com).

## Getting Started

1. **Fork** the repository on GitHub
2. **Clone** your fork locally:
   ```bash
   git clone https://github.com/<your-username>/izone-go.git
   cd izone-go
   ```
3. **Create a branch** for your changes:
   ```bash
   git checkout -b feat/your-feature-name
   ```

## Project Structure

```
izone-go/
├── backend/             # Python FastAPI backend
│   ├── app/             # Application core
│   │   ├── api/         # API routes and services
│   │   ├── core/        # Configuration and Redis setup
│   │   └── models/      # Pydantic data models
│   ├── scraper/         # iZone web scraper
│   │   ├── auth/        # Authentication & session management
│   │   ├── endpoints/   # Scraper endpoint handlers
│   │   ├── httpc/       # HTTP client utilities
│   │   └── parser/      # HTML response parsers
│   └── test/            # Backend tests
├── mobile_interface/    # Flutter mobile application
│   ├── lib/             # Dart source code
│   ├── android/         # Android platform code
│   ├── ios/             # iOS platform code
│   └── test/            # Flutter widget tests
└── docker-compose.yml   # Docker orchestration
```

## Development Setup

### Prerequisites

- **Python** >= 3.12
- **uv** (Python package manager) — [Install uv](https://docs.astral.sh/uv/getting-started/installation/)
- **Flutter** SDK >= 3.12.1 — [Install Flutter](https://docs.flutter.dev/get-started/install)
- **Docker** & **Docker Compose** (optional, for containerized development)
- **Redis** (for caching)

### Backend Setup

```bash
cd backend

# Create environment file
cp ../.env.example .env
# Edit .env with your Sunway iZone credentials

# Install dependencies
uv sync

# Run the development server
uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Mobile App Setup

```bash
cd mobile_interface

# Get dependencies
flutter pub get

# Run on connected device/emulator
flutter run
```

### Docker Setup

```bash
# Start all services
docker compose up -d

# View logs
docker compose logs -f backend
```

## Making Changes

1. **Keep changes focused** — One feature or fix per pull request
2. **Write tests** — Add tests for new functionality
3. **Update documentation** — Keep the README and inline docs up to date
4. **Test your changes** — Ensure all tests pass before submitting

### Backend Changes

```bash
cd backend

# Run tests
uv run pytest

# Run tests with coverage
uv run pytest --cov=app --cov=scraper
```

### Mobile Changes

```bash
cd mobile_interface

# Run tests
flutter test

# Analyze code
flutter analyze
```

## Coding Standards

### Python (Backend)

- Follow [PEP 8](https://peps.python.org/pep-0008/) style guidelines
- Maximum line length: **120 characters**
- Use type hints for function signatures
- Write docstrings for public functions and classes
- Use `async/await` for asynchronous operations

### Dart (Mobile)

- Follow the official [Dart Style Guide](https://dart.dev/effective-dart/style)
- Use the project's `analysis_options.yaml` lint rules
- Keep widgets small and composable
- Use proper state management patterns

### General

- Use the `.editorconfig` settings (your editor should pick them up automatically)
- Remove unused imports and dead code
- Keep functions focused and concise

## Commit Convention

We follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):

```
<type>(<scope>): <description>

[optional body]

[optional footer(s)]
```

### Types

| Type       | Description                          |
|------------|--------------------------------------|
| `feat`     | A new feature                        |
| `fix`      | A bug fix                            |
| `docs`     | Documentation only changes           |
| `style`    | Code style changes (formatting, etc) |
| `refactor` | Code refactoring                     |
| `test`     | Adding or updating tests             |
| `chore`    | Maintenance tasks                    |
| `ci`       | CI/CD changes                        |
| `perf`     | Performance improvements             |

### Scopes

- `backend` — Backend API changes
- `mobile` — Flutter app changes
- `scraper` — Web scraper changes
- `docker` — Docker configuration
- `deps` — Dependency updates

### Examples

```
feat(backend): add attendance tracking endpoint
fix(scraper): handle session timeout during timetable fetch
docs: update README with setup instructions
chore(deps): bump FastAPI to 0.137.0
```

## Pull Request Process

1. **Update your branch** with the latest `main`:
   ```bash
   git fetch origin
   git rebase origin/main
   ```
2. **Push your branch** and open a PR against `main`
3. **Fill out the PR template** completely
4. **Request a review** from a maintainer
5. **Address feedback** — Make requested changes and push updates
6. **Squash commits** if requested before merge

### PR Requirements

- ✅ All CI checks pass
- ✅ At least one approving review
- ✅ No merge conflicts
- ✅ PR template filled out
- ✅ Tests added for new functionality

## Reporting Issues

Use [GitHub Issues](https://github.com/nathangtg/izone-go/issues) to report bugs or request features. Please use the provided issue templates:

- 🐛 **Bug Report** — For reporting bugs
- ✨ **Feature Request** — For suggesting new features

## Questions?

Feel free to open a [Discussion](https://github.com/nathangtg/izone-go/discussions) if you have questions about contributing.

---

Thank you for contributing to iZone! 🚀
