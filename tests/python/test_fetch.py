# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

import gzip
import json
import subprocess
import sys
import time
import unittest

from common import ROOT, Server, load

SCRIPT = "neon-rss/contents/code/fetch.py"
fetch = load(SCRIPT)

RSS = """<?xml version="1.0"?><rss xmlns:media="http://search.yahoo.com/mrss/"><channel><title>My &amp; feed</title>
<item><title>Old</title><link>/old</link><pubDate>Mon, 05 Jan 2026 10:00:00 GMT</pubDate></item>
<item><media:title>Not this</media:title><title>New &lt;b&gt;bold&lt;/b&gt;</title>
<guid>https://example.org/new</guid><pubDate>Tue, 06 Jan 2026 10:00:00 GMT</pubDate></item>
</channel></rss>"""
ATOM = """<feed xmlns="http://www.w3.org/2005/Atom"><title>Atom</title><entry><title>One</title>
<link rel="self" href="https://example.org/self"/><link href="https://example.org/1"/>
<updated>2026-01-05T10:00:00Z</updated></entry></feed>"""


def titles(text, limit=10):
    data = text if isinstance(text, bytes) else text.encode()
    return [i["title"] for i in fetch.parse_feed(data, "https://example.org/feed", limit)[1]]


class Parsing(unittest.TestCase):
    def test_rss(self):
        title, items = fetch.parse_feed(RSS.encode(), "https://example.org/feed", 10)
        self.assertEqual(title, "My & feed")
        self.assertEqual([i["title"] for i in items], ["New bold", "Old"])
        self.assertEqual([i["link"] for i in items], ["https://example.org/new", "https://example.org/old"])
        self.assertEqual(items[1]["time"], 1767607200)

    def test_atom(self):
        _, items = fetch.parse_feed(ATOM.encode(), "https://example.org/", 10)
        self.assertEqual(items, [{"title": "One", "link": "https://example.org/1", "time": 1767607200}])

    def test_limit(self):
        self.assertEqual(titles(RSS, 1), ["New bold"])

    def test_repairs(self):
        for body, want in (("Fish & chips", "Fish & chips"), ("caf&eacute;", "café"), ("a\x0bb", "ab"),
                           ("<![CDATA[A & B &eacute;]]>", "A & B é"), ("AT&T; now", "AT&T; now")):
            with self.subTest(body):
                self.assertEqual(titles(f"<rss><channel><item><title>{body}</title></item></channel></rss>"), [want])

    def test_encodings(self):
        for encoding in ("utf-8", "utf-16", "iso-8859-1", "windows-1252"):
            with self.subTest(encoding):
                text = f'<?xml version="1.0" encoding="{encoding}"?><rss><item><title>é</title></item></rss>'
                self.assertEqual(titles(text.encode(encoding)), ["é"])

    def test_not_a_feed(self):
        for text in ("", "<html><body/></html>", "{}", "<rss><item>", '<!DOCTYPE r [<!ENTITY a "b">]><rss>&a;</rss>'):
            with self.subTest(text), self.assertRaisesRegex(fetch.FeedError, "NOT_A_FEED"):
                titles(text)

    def test_entities(self):
        """An entity that refers to others can expand to gigabytes, in whatever encoding it comes."""
        for encoding in ("utf-8", "utf-16", "utf-16-le", "utf-16-be", "utf-32"):
            for body in ("&b;", "&b; &nbsp;", "x"):       # &nbsp; needs the repairing second try
                with self.subTest(encoding=encoding, body=body), self.assertRaisesRegex(fetch.FeedError, "NOT_A_FEED"):
                    titles(('<!DOCTYPE r [<!ENTITY a "aaaa"><!ENTITY b "&a;&a;&a;">]>'
                            f"<rss><item><title>{body}</title></item></rss>").encode(encoding))

    def test_doctype_alone_is_fine(self):
        self.assertEqual(titles('<!DOCTYPE rss PUBLIC "-//Netscape//DTD RSS 0.91//EN" "http://example.org/rss.dtd">'
                                "<rss><item><title>x</title></item></rss>"), ["x"])

    def test_hostile_sizes(self):
        """Each of these took seconds to hours, or gigabytes, for a feed that's small enough to accept."""
        million = 1_000_000
        for name, body in {"open CDATA": "<rss>&" + "<![CDATA[" * million, "closed CDATA": "<![CDATA[]]>&" * (million // 2),
                           "nested": "<a>" * million, "many": "<rss>" + "<a/>" * million + "</rss>",
                           "ampersands": "&" * (4 * million), "names": "&" + "a" * (4 * million),
                           "nested items": "<rss>" + "<item><description>" * million,
                           "tags in title": "<rss><item><title>" + "&lt;a" * million + "</title></item></rss>",
                           "half entities": "<rss><item><title>" + "&amp;amp" * million + "</title></item></rss>"}.items():
            with self.subTest(name):
                start = time.monotonic()
                try:
                    titles(body)
                except fetch.FeedError as error:
                    self.assertIn(str(error), ("NOT_A_FEED", "TOO_BIG"))
                self.assertLess(time.monotonic() - start, 10)

    def test_cdata_is_left_alone(self):
        repair = str.upper
        for text, want in (("a<![CDATA[b]]>c", "A<![CDATA[b]]>C"), ("a<![CDATA[b", "A<![CDATA[B"), ("ab", "AB"), ("", ""),
                           ("<![CDATA[a]]><![CDATA[b]]>c", "<![CDATA[a]]><![CDATA[b]]>C")):
            self.assertEqual(fetch.outside_cdata(text, repair), want)

    def test_only_web_links(self):
        for link in ("javascript:alert(1)", "file:///etc/passwd", "data:text/html,x", "smb://host/x", "http://[bad"):
            with self.subTest(link):
                _, items = fetch.parse_feed(f"<rss><item><title>x</title><link>{link}</link></item></rss>".encode(),
                                            "https://example.org/", 5)
                self.assertEqual(items[0]["link"], "")

    def test_clean(self):
        self.assertEqual(fetch.clean("a\n\u202eb\u200b  c"), "a b c")
        self.assertEqual(fetch.clean("1 &amp;lt; 2"), "1 < 2")
        self.assertEqual(len(fetch.clean("x" * 1000)), fetch.MAX_TITLE)

    def test_dates(self):
        self.assertEqual(fetch.timestamp("nonsense"), 0)
        self.assertEqual(fetch.timestamp(""), 0)
        self.assertLessEqual(fetch.timestamp("Fri, 01 Jan 2100 00:00:00 GMT"), time.time())


class Downloading(unittest.TestCase):
    def test_everything(self):
        bomb = gzip.compress(b"\0" * (fetch.MAX_BYTES + 10))
        pages = {"/rss": (200, {}, RSS.encode()), "/gzip": (200, {"Content-Encoding": "gzip"}, gzip.compress(ATOM.encode())),
                 "/bomb": (200, {}, bomb), "/big": (200, {}, b" " * (fetch.MAX_BYTES + 10)), "/empty": (200, {}, b"<rss/>"),
                 "/moved": (302, {"Location": "/rss"}, b""), "/file": (302, {"Location": "file:///etc/passwd"}, b""),
                 "/ftp": (302, {"Location": "ftp://127.0.0.1:1/x"}, b"")}
        want = {"/rss": "", "/gzip": "", "/bomb": "TOO_BIG", "/big": "TOO_BIG", "/empty": "EMPTY_FEED", "/moved": "",
                "/file": "HTTP_302", "/ftp": "BAD_ADDRESS", "/none": "HTTP_404"}
        with Server(pages) as server:
            urls = [server.url + path for path in want] + ["file:///etc/passwd", "http://127.0.0.1:1/"]
            out = subprocess.run([sys.executable, "-I", ROOT / SCRIPT, "5", *urls],
                                 capture_output=True, text=True, timeout=30)
        replies = json.loads(out.stdout)
        self.assertEqual([r["url"] for r in replies], urls)
        self.assertEqual([r["error"] for r in replies], [*want.values(), "BAD_ADDRESS", "OFFLINE"])
        self.assertTrue(out.stdout.isascii())


if __name__ == "__main__":
    unittest.main()
