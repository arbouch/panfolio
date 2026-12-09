# Panfolio Scraper Service

Optional FastAPI wrapper around [Scrapling](https://pypi.org/project/scrapling/)
for recipe and social-page fetching. Panfolio works without this service and
falls back to direct HTTP requests.

## Why this shape

Scrapling is **not vendored or copied into the repository**. The service depends
on the published PyPI release `scrapling[fetchers]==0.5.1` (BSD-3-Clause). This
keeps Panfolio's repository small, avoids carrying browser binaries in the app,
and lets the service deploy independently.

If the upstream GitHub repository disappears, the pinned PyPI wheel and sdist
remain installable and a copy can be mirrored. See `NOTICE.md`.

## Run with Docker

```bash
docker build -t panfolio-scraper .
docker run --rm -p 8001:8001 panfolio-scraper
```

The image installs Scrapling's browsers, so it is large. To run only the fast
HTTP fetcher and skip the browser install, build with
`--build-arg SCRAPER_ENABLE_BROWSER=false`.

## Run locally

Requires Python 3.10+.

```bash
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
scrapling install
uvicorn app:app --host 127.0.0.1 --port 8001
```

## API

`GET /health`

```json
{"status":"ok","browser_enabled":true}
```

`POST /extract`

```json
{
  "url": "https://example.com/recipe",
  "mode": "auto"
}
```

`mode` is `auto`, `static`, or `stealth`. `auto` tries the fast HTTP fetcher and
uses the stealth browser when the page is blocked, empty, or JavaScript-heavy.

Response:

```json
{
  "url": "https://example.com/recipe",
  "status": 200,
  "html": "<!doctype html>...",
  "mode": "static"
}
```

## Configure Panfolio

```bash
flutter run -d chrome --dart-define=SCRAPER_URL=http://localhost:8001
```

For production builds, point at an HTTPS service:

```bash
flutter build web --dart-define=SCRAPER_URL=https://scraper.example.com
```

If `SCRAPER_API_TOKEN` is set on the service, pass the same value to the app:

```bash
flutter run -d chrome \
  --dart-define=SCRAPER_URL=http://localhost:8001 \
  --dart-define=SCRAPER_TOKEN=change-me
```

A token compiled into a web app is not secret. Use it only as a lightweight
gate, and put real authentication and rate limiting in front of any public
deployment.

## Service settings

| Variable | Default | Purpose |
| --- | --- | --- |
| `SCRAPER_API_TOKEN` | empty | Optional bearer token. |
| `SCRAPER_CORS_ORIGINS` | `*` | Comma-separated allowed web origins. |
| `SCRAPER_ENABLE_BROWSER` | `true` | Enable Scrapling's stealth browser. |
| `SCRAPER_MAX_HTML_CHARS` | `5000000` | Maximum HTML returned. |
| `SCRAPER_STATIC_TIMEOUT` | `20` | Seconds for HTTP fetches. |
| `SCRAPER_STEALTH_TIMEOUT` | `75` | Seconds for browser fetches. |
| `SCRAPER_STATIC_CONCURRENCY` | `8` | Concurrent HTTP fetches. |
| `SCRAPER_STEALTH_CONCURRENCY` | `1` | Concurrent browser fetches. |

## Security and limits

- Only `http` and `https` URLs are accepted.
- Credentials in URLs, private hostnames, and non-global IP addresses are
  rejected. The static fetcher uses Scrapling's safe redirect mode, which
  rejects redirects targeting private/internal addresses; the final URL is
  checked as well.
- The stealth browser follows navigation and redirects internally. Its final
  URL is validated after navigation, but requests to intermediate redirect
  targets are not individually blocked. Run browser mode only in an isolated
  container/network with outbound egress rules, never with access to your
  private network.
- DNS rebinding is still possible between name resolution and the actual fetch.
  Use container/network isolation as the primary defence.
- Do not expose the service publicly without authentication, rate limiting, and
  request-size limits at a reverse proxy.
- Respect websites' terms of service and robots.txt. Scrapling is used here only
  to fetch a page at the user's request for personal recipe import.

## Deletion risk

The GitHub project could be removed, but version `0.5.1` is published on PyPI.
Pinning the version and optionally archiving the wheel/sdist or mirroring it on
an internal index preserves installability. This repository intentionally does
not redistribute Scrapling's source.
