from __future__ import annotations

import asyncio
import ipaddress
import os
import socket
from typing import Literal
from urllib.parse import urlsplit

from fastapi import FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from scrapling.fetchers import AsyncFetcher, StealthyFetcher

PLACEHOLDER_TITLES = (
    "just a moment",
    "attention required",
    "access denied",
    "enable javascript",
    "captcha",
    "verify you are human",
    "please wait",
    "wafchallenge",
    "checking your browser",
    "challenge-platform",
)

BROWSER_ENABLED = os.getenv("SCRAPER_ENABLE_BROWSER", "true").lower() == "true"
API_TOKEN = os.getenv("SCRAPER_API_TOKEN", "")
MAX_HTML_CHARS = int(os.getenv("SCRAPER_MAX_HTML_CHARS", "5000000"))
STATIC_TIMEOUT = float(os.getenv("SCRAPER_STATIC_TIMEOUT", "20"))
STEALTH_TIMEOUT = float(os.getenv("SCRAPER_STEALTH_TIMEOUT", "75"))
CORS_ORIGINS = [
    origin.strip()
    for origin in os.getenv("SCRAPER_CORS_ORIGINS", "*").split(",")
    if origin.strip()
]

static_semaphore = asyncio.Semaphore(
    int(os.getenv("SCRAPER_STATIC_CONCURRENCY", "8"))
)
stealth_semaphore = asyncio.Semaphore(
    int(os.getenv("SCRAPER_STEALTH_CONCURRENCY", "1"))
)

app = FastAPI(
    title="Panfolio Scraper",
    version="1.0.0",
    description="Optional Scrapling-backed page fetcher for Panfolio imports.",
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_methods=["POST", "GET", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)


class ExtractRequest(BaseModel):
    url: str = Field(min_length=8, max_length=2048)
    mode: Literal["auto", "static", "stealth"] = "auto"


class ExtractResponse(BaseModel):
    url: str
    status: int
    html: str
    mode: str


def validate_public_url(url: str) -> str:
    parts = urlsplit(url)
    if parts.scheme not in ("http", "https"):
        raise HTTPException(status_code=400, detail="Only http and https URLs are allowed.")
    if not parts.hostname:
        raise HTTPException(status_code=400, detail="The URL has no hostname.")
    if parts.username or parts.password:
        raise HTTPException(status_code=400, detail="URLs with credentials are not allowed.")
    host = parts.hostname.lower()
    if host == "localhost" or host.endswith((".local", ".internal", ".localhost")):
        raise HTTPException(status_code=400, detail="Private hostnames are not allowed.")
    try:
        infos = socket.getaddrinfo(host, parts.port or 443, type=socket.SOCK_STREAM)
    except socket.gaierror as error:
        raise HTTPException(status_code=400, detail="The hostname could not be resolved.") from error
    for info in infos:
        address = info[4][0]
        try:
            ip = ipaddress.ip_address(address)
        except ValueError as error:
            raise HTTPException(status_code=400, detail="The hostname resolved to an invalid address.") from error
        if not ip.is_global:
            raise HTTPException(status_code=400, detail="Private or reserved network addresses are not allowed.")
    return url


def response_html(page: object) -> str:
    body = getattr(page, "body", b"")
    if isinstance(body, str):
        return body
    if isinstance(body, bytes):
        encoding = getattr(page, "encoding", None) or "utf-8"
        return body.decode(encoding, errors="replace")
    return ""


def looks_blocked(status: int, html: str) -> bool:
    if status >= 400:
        return True
    lowered = html[:20000].lower()
    return any(marker in lowered for marker in PLACEHOLDER_TITLES)


def enforce_size(html: str) -> str:
    if len(html) > MAX_HTML_CHARS:
        raise HTTPException(status_code=413, detail="The page is too large to import.")
    return html


async def fetch_static(url: str) -> tuple[int, str]:
    async with static_semaphore:
        try:
            page = await asyncio.wait_for(AsyncFetcher.get(url), timeout=STATIC_TIMEOUT)
        except asyncio.TimeoutError as error:
            raise HTTPException(status_code=504, detail="Static fetch timed out.") from error
    validate_public_url(page.url or url)
    status = int(getattr(page, "status", 0))
    return status, enforce_size(response_html(page))


async def fetch_stealth(url: str) -> tuple[int, str]:
    if not BROWSER_ENABLED:
        raise HTTPException(status_code=503, detail="Browser fetching is disabled.")
    async with stealth_semaphore:
        try:
            page = await asyncio.wait_for(
                StealthyFetcher.async_fetch(
                    url,
                    headless=True,
                    network_idle=True,
                    timeout=int(STEALTH_TIMEOUT * 1000),
                    wait=500,
                ),
                timeout=STEALTH_TIMEOUT + 10,
            )
        except asyncio.TimeoutError as error:
            raise HTTPException(status_code=504, detail="Browser fetch timed out.") from error
    validate_public_url(page.url or url)
    status = int(getattr(page, "status", 0))
    return status, enforce_size(response_html(page))


@app.get("/health")
async def health() -> dict[str, object]:
    return {
        "status": "ok",
        "browser_enabled": BROWSER_ENABLED,
    }


@app.post("/extract", response_model=ExtractResponse)
async def extract(
    payload: ExtractRequest,
    authorization: str | None = Header(default=None),
) -> ExtractResponse:
    if API_TOKEN and authorization != f"Bearer {API_TOKEN}":
        raise HTTPException(status_code=401, detail="Missing or invalid scraper token.")
    if payload.mode == "stealth" and not BROWSER_ENABLED:
        raise HTTPException(status_code=503, detail="Browser fetching is disabled.")

    url = validate_public_url(payload.url)
    used_mode = "static"
    status = 0
    html = ""

    if payload.mode in ("auto", "static"):
        try:
            status, html = await fetch_static(url)
        except HTTPException:
            if payload.mode == "static":
                raise
        if payload.mode == "static":
            return ExtractResponse(url=url, status=status, html=html, mode=used_mode)

    needs_browser = payload.mode == "stealth" or not html or looks_blocked(status, html)
    if needs_browser and BROWSER_ENABLED:
        used_mode = "stealth"
        status, html = await fetch_stealth(url)

    if not html:
        raise HTTPException(status_code=502, detail="The page returned no content.")
    return ExtractResponse(url=url, status=status, html=html, mode=used_mode)
