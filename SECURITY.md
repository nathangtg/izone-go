<![CDATA[# Security Policy

## Current Deployment Model

> **Note**: iZone currently runs **entirely locally** — both the backend API and Redis cache operate on the developer's/user's own machine. There is no cloud-hosted endpoint at this time. As a result, the attack surface is minimal and limited to local access.
>
> This policy will be updated when cloud hosting is introduced.

## Supported Versions

| Version | Supported          |
| ------- | ------------------ |
| 1.x.x   | ✅ Supported       |
| < 1.0   | ❌ Not supported   |

## Reporting a Vulnerability

If you discover a security vulnerability — even in a locally-run project — please report it responsibly.

### How to Report

**⚠️ Please do NOT open a public GitHub issue for security vulnerabilities.**

Instead, please send an email to **nathanginting2007@gmail.com** with:

1. **Subject**: `[SECURITY] Brief description of the vulnerability`
2. **Description**: A detailed description of the vulnerability
3. **Steps to reproduce**: Step-by-step instructions to reproduce the issue
4. **Impact assessment**: Your assessment of the potential impact
5. **Suggested fix**: If you have a suggested fix, please include it

### What to Expect

- **Acknowledgment**: We will acknowledge your report within **48 hours**
- **Assessment**: We will assess and respond within **5 business days**
- **Resolution**: Critical vulnerabilities will be addressed within **30 days**
- **Credit**: You will be credited in the fix announcement (unless you prefer anonymity)

### Scope

Even in a local-first setup, the following are in scope:

- **Credential handling**: How iZone credentials are stored, transmitted, or logged
- **Dependency vulnerabilities**: Known CVEs in third-party packages
- **Code injection**: Unsafe parsing of scraped HTML content
- **Data leakage**: Sensitive data inadvertently exposed in logs, caches, or git history

### Out of Scope

- Issues in Sunway iZone itself (report those to Sunway University)
- Attacks requiring physical access to the user's device
- Social engineering attacks

### Future: Cloud Deployment

When iZone is hosted on a cloud endpoint, this policy will expand to cover:

- API authentication & authorization
- Rate limiting and DDoS protection
- Data encryption in transit and at rest
- Infrastructure security (container hardening, secrets management)

## Security Best Practices for Contributors

1. **Never commit secrets**: Use `.env` files (gitignored) for sensitive data
2. **Use `.env.example`**: Document required environment variables without real values
3. **Review dependencies**: Check for known vulnerabilities before adding new packages
4. **Sanitize scraped content**: Never trust raw HTML from external sources
5. **Keep credentials local**: All authentication data stays on the user's machine
]]>
