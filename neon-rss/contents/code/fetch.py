#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Fetch RSS / Atom feeds and print their headlines as one line of JSON.

    fetch.py <headlines per feed> <url>...

Runs as its own process so that slow servers, huge files and broken XML can't
hold up Plasma: the widget only gets a short, clean list. Feeds are fetched in
parallel, and whatever hasn't answered by DEADLINE is reported as a TIMEOUT.
Uses only Python's standard library.

Output: [{"url", "title", "error", "items": [{"title", "link", "time"}]}], in the
order the feeds were given. "time" is a Unix timestamp, 0 if unknown.
"""

import html
import json
import os
import re
import resource
import socket
import ssl
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import zlib
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from xml.etree import ElementTree
from xml.parsers import expat

DEADLINE = 15                   # seconds for everything together
SOCKET_TIMEOUT = 10             # seconds without any data
MAX_BYTES = 8 * 1024 * 1024     # per feed, also after decompression
MAX_ELEMENTS = 200_000          # per feed: each takes far more memory than its few bytes of XML
MAX_DEPTH = 100
MAX_MEMORY = 1536 * 1024 * 1024 # for the process, if something else gets out of hand
MAX_TITLE = 300                 # characters
PARALLEL = 8

ATOM = "{http://www.w3.org/2005/Atom}"
DC = "{http://purl.org/dc/elements/1.1/}"
XML_ENTITIES = {"amp", "lt", "gt", "quot", "apos"}


class FeedError(Exception):
    """Its text is the reason shown in the widget."""


class WebOnly(urllib.request.HTTPRedirectHandler):
    """Follows redirects, but not to ftp:, which urllib allows as well."""

    def redirect_request(self, request, reply, code, message, headers, url):
        if not re.match(r"https?://", url, re.I):
            raise FeedError("BAD_ADDRESS")
        return super().redirect_request(request, reply, code, message, headers, url)


def download(url):
    if not re.match(r"https?://", url, re.I):
        raise FeedError("BAD_ADDRESS")
    request = urllib.request.Request(url, headers={
        "User-Agent": "Mozilla/5.0 (compatible; neon-rss/0.1.0; +https://github.com/pgaetani/neon-kde-widgets-extra)",
        "Accept": "application/rss+xml, application/atom+xml, application/xml;q=0.9, */*;q=0.5",
        "Accept-Encoding": "gzip",
    })
    chunks, size = [], 0
    with urllib.request.build_opener(WebOnly).open(request, timeout=SOCKET_TIMEOUT) as reply:
        while chunk := reply.read(65536):
            size += len(chunk)
            if size > MAX_BYTES:
                raise FeedError("TOO_BIG")
            chunks.append(chunk)
        final_url = reply.geturl()
    data = b"".join(chunks)
    if data[:2] == b"\x1f\x8b":
        unzip = zlib.decompressobj(wbits=31)
        data = unzip.decompress(data, MAX_BYTES)
        if unzip.unconsumed_tail:
            raise FeedError("TOO_BIG")
    return data, final_url


def build_tree(data):
    """Parse XML that can't be trusted: like ElementTree.fromstring, but with limits."""
    builder = ElementTree.TreeBuilder()
    parser = expat.ParserCreate(namespace_separator="}")
    parser.buffer_text = True
    depth = count = 0

    def name(tag):
        return "{" + tag if "}" in tag else tag

    def start(tag, attributes):
        nonlocal depth, count
        depth += 1
        count += 1
        if depth > MAX_DEPTH or count > MAX_ELEMENTS:
            raise FeedError("TOO_BIG")
        builder.start(name(tag), {name(k): v for k, v in attributes.items()})

    def end(tag):
        nonlocal depth
        depth -= 1
        builder.end(name(tag))

    # No feed needs its own entities, and they can expand to gigabytes. The parser reports
    # them whatever the encoding, unlike a search through the bytes.
    def entity(*_):
        raise FeedError("NOT_A_FEED")

    parser.StartElementHandler = start
    parser.EndElementHandler = end
    parser.CharacterDataHandler = builder.data
    parser.EntityDeclHandler = entity
    parser.Parse(data, True)
    return builder.close()


def outside_cdata(text, repair):
    """Apply repair() to the text, except to CDATA, which isn't parsed."""
    parts, at = [], 0
    while (start := text.find("<![CDATA[", at)) >= 0 and (end := text.find("]]>", start)) >= 0:
        parts += [repair(text[at:start]), text[start:end + 3]]
        at = end + 3
    return "".join([*parts, repair(text[at:])])


def parse_xml(data):
    try:
        return build_tree(data.strip())
    except (expat.ExpatError, ValueError, LookupError):
        pass
    # Second try, repairing what real feeds get wrong: HTML entities, stray "&",
    # control characters, and encodings the XML parser doesn't know
    declared = re.search(rb"""encoding=["']([\w.-]+)""", data[:200])
    try:
        text = data.decode(declared.group(1).decode() if declared else "utf-8", "replace")
    except LookupError:
        text = data.decode("utf-8", "replace")
    text = re.sub(r"^\s*<\?xml.*?\?>", "", text.lstrip("\ufeff"), count=1, flags=re.S)
    text = re.sub(r"[\x00-\x08\x0b\x0c\x0e-\x1f\ufffe\uffff]", "", text)

    def entity(match):
        name = match.group(1)
        if not name:
            return "&amp;"
        if name in XML_ENTITIES:
            return match.group(0)
        return html.escape(html.unescape(match.group(0)))
    text = outside_cdata(text, lambda part: re.sub(r"&(?!#)(?:(\w+);)?", entity, part))
    try:
        return build_tree(text.strip())
    except (expat.ExpatError, ValueError):
        raise FeedError("NOT_A_FEED") from None


def clean(text):
    """One line of plain text: feeds put HTML in titles, sometimes escaped twice."""
    text = html.unescape(text or "")
    text = html.unescape(re.sub(r"</?[a-zA-Z][^<>]*>", "", text))
    # Control and text-direction characters could garble the line around them
    text = re.sub(r"[\x00-\x1f\x7f-\x9f\u200b\u200e\u200f\u2028-\u202e\u2066-\u2069\ufeff]", " ", text)
    text = " ".join(text.split())
    return text if len(text) <= MAX_TITLE else text[:MAX_TITLE - 1].rstrip() + "…"


def text_of(element):
    return "" if element is None else "".join(element.itertext())


def timestamp(text):
    text = text.strip()
    if not text:
        return 0
    for parse in (parsedate_to_datetime, lambda t: datetime.fromisoformat(t.replace("Z", "+00:00"))):
        try:
            when = parse(text)
            if when.tzinfo is None:
                when = when.replace(tzinfo=timezone.utc)
            # Some feeds list planned articles; don't show an age below zero
            return max(0, min(int(when.timestamp()), int(time.time())))
        except (ValueError, TypeError, IndexError, OverflowError):
            continue
    return 0


def link_of(item, ns, base):
    if ns == ATOM:
        links = item.findall(ns + "link")
        best = next((x for x in links if x.get("rel", "alternate") == "alternate"), None)
        link = best.get("href", "") if best is not None else ""
    else:
        link = text_of(item.find(ns + "link")).strip()
        guid = item.find(ns + "guid")
        if not link and guid is not None and guid.get("isPermaLink", "true") == "true":
            link = text_of(guid).strip()
    try:
        link = urllib.parse.urljoin(base, link.strip()) if link else ""
    except ValueError:
        return ""
    return link if re.match(r"https?://", link, re.I) else ""


def parse_feed(data, base, limit):
    root = parse_xml(data)
    kind = root.tag.rpartition("}")[2]
    if kind not in ("rss", "RDF", "feed"):
        raise FeedError("NOT_A_FEED")
    feed_title, items = "", []
    for element in root.iter():
        # Tags are looked up in the element's own namespace, so that
        # <media:title> and the like aren't taken for the headline
        space, _, name = element.tag.rpartition("}")
        ns = space + "}" if space else ""
        if name in ("channel", "feed") and not feed_title:
            feed_title = clean(text_of(element.find(ns + "title")))
        elif name in ("item", "entry"):
            title = clean(text_of(element.find(ns + "title")))
            if not title:           # microblogs have no titles
                title = clean(text_of(element.find(ns + ("summary" if ns == ATOM else "description"))))
            if not title:
                continue
            date = next((text_of(d) for tag in (ns + "pubDate", ns + "published", ns + "updated", DC + "date")
                         if (d := element.find(tag)) is not None), "")
            items.append({"title": title, "link": link_of(element, ns, base), "time": timestamp(date)})
    # Newest first; feeds without dates keep their own order
    items.sort(key=lambda item: -item["time"])
    return feed_title, items[:limit]


def error_name(error):
    if isinstance(error, FeedError):
        return str(error)
    if isinstance(error, MemoryError):
        return "TOO_BIG"
    if isinstance(error, urllib.error.HTTPError):
        return f"HTTP_{error.code}"
    reason = getattr(error, "reason", error)
    if isinstance(reason, TimeoutError):
        return "TIMEOUT"
    if isinstance(reason, socket.gaierror):
        return "HOST_NOT_FOUND"
    if isinstance(reason, ssl.SSLError):
        return "TLS_ERROR"
    if isinstance(reason, OSError):
        return "OFFLINE"
    return "BAD_REPLY"


def main():
    resource.setrlimit(resource.RLIMIT_DATA, (MAX_MEMORY, MAX_MEMORY))
    limit = max(1, int(sys.argv[1]))
    urls = sys.argv[2:]
    results = [{"url": url, "title": "", "error": "TIMEOUT", "items": []} for url in urls]
    slots = threading.Semaphore(PARALLEL)
    lock = threading.Lock()

    def work(index):
        with slots:
            try:
                data, base = download(urls[index])
                title, items = parse_feed(data, base, limit)
                result = {"title": title, "items": items, "error": "" if items else "EMPTY_FEED"}
            except Exception as error:      # one bad feed must not cost the others
                result = {"error": error_name(error)}
        with lock:
            results[index].update(result)

    # Daemon threads: a stuck one (e.g. in a DNS lookup) doesn't delay the exit
    threads = [threading.Thread(target=work, args=(i,), daemon=True) for i in range(len(urls))]
    end = time.monotonic() + DEADLINE
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join(max(0, end - time.monotonic()))
    with lock:
        # Plain ASCII, so the system's text encoding doesn't matter
        sys.stdout.write(json.dumps(results) + "\n")
        sys.stdout.flush()
        os._exit(0)


if __name__ == "__main__":
    main()
