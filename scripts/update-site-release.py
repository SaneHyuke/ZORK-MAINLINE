#!/usr/bin/env python3
"""Update release links in the static site using GitHub's latest release JSON."""
import html
import json
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit


def https_url(value):
    if not isinstance(value, str) or any(c.isspace() for c in value):
        return None
    try:
        parsed = urlsplit(value)
        if parsed.scheme == "https" and parsed.hostname and not parsed.username and not parsed.password:
            return value
    except ValueError:
        pass
    return None


def update_page(page, release):
    tag = release.get("tag_name")
    release_url = https_url(release.get("html_url"))
    if not isinstance(tag, str) or not tag or not release_url:
        raise ValueError("Release inválida")

    iso_url = None
    for line in (release.get("body") or "").splitlines():
        if "download iso" in line.lower():
            match = re.search(r"https://[^\s<>]+", line)
            if match:
                iso_url = https_url(match.group().rstrip(").,"))
                if iso_url:
                    break
    assets = release.get("assets") or []
    sha_url = next((https_url(a.get("browser_download_url")) for a in assets
                    if a.get("name") == "SHA256SUMS" and https_url(a.get("browser_download_url"))), None)
    values = {"iso": iso_url or release_url, "sha": sha_url or release_url, "release": release_url}
    for key, value in values.items():
        pattern = rf'(<a\b[^>]*\bdata-release="{key}"[^>]*\bhref=")[^"]*(")'
        page, count = re.subn(pattern, lambda m: m[1] + html.escape(value, quote=True) + m[2], page)
        if count != 1:
            raise ValueError(f"Marcador de link inválido: {key}")
    page, count = re.subn(r'(<strong\b[^>]*\bdata-release="tag"[^>]*>)[^<]*(</strong>)',
                          lambda m: m[1] + html.escape(tag) + m[2], page)
    if not count:
        raise ValueError("Marcador de versão ausente")
    if not iso_url:
        page = re.sub(r'(<a\b[^>]*\bdata-release="iso"[^>]*>)[^<]*(</a>)',
                      r'\1Ver release\2', page)
    if not sha_url:
        page = re.sub(r'(<a\b[^>]*\bdata-release="sha"[^>]*>)[^<]*(</a>)',
                      r'\1Consultar checksums\2', page)
    return page


if __name__ == "__main__":
    path = Path(sys.argv[1])
    path.write_text(update_page(path.read_text(encoding="utf-8"), json.load(sys.stdin)), encoding="utf-8")
