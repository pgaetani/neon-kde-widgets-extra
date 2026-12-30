# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Checks of the translations in po/."""

import ast
import re
import shutil
import subprocess
import sys
import unittest

from common import ROOT, WIDGETS

LANGUAGES = sorted((ROOT / "po").glob("*.po"))
SOURCES = [f for folder in [*WIDGETS, ROOT / "shared"] for f in sorted(folder.rglob("*"))
           if f.suffix in (".py", ".js", ".qml")]
# Words in the same form as the codes, but never on screen as a problem
NO_PROBLEMS = {"HIGHSPEED_RAIL", "NIGHT_RAIL", "REGIONAL_RAIL", "LONG_DISTANCE",    # Transitous
               "LC_ALL", "XDG_STATE_HOME", "PIPEWIRE_PROPS", "NEON_TOKEN",          # environment
               "NO_HISTORY"}                                                        # has a text of its own


def entries(po):
    """(context, text, translation) of every text in a .po or .pot file."""
    for block in po.read_text().split("\n\n")[1:]:
        yield tuple("".join(map(ast.literal_eval, re.findall('^".*"$', part[1], re.M))) if part else ""
                    for part in (re.search(rf'^{key} ((?:".*"\n?)+)', block, re.M)
                                 for key in ("msgctxt", "msgid", "msgstr")))


class Translations(unittest.TestCase):
    @unittest.skipUnless(shutil.which("xgettext"), "needs gettext")
    def test_up_to_date(self):
        """If this fails after changing a text, run po/update.py"""
        check = subprocess.run([sys.executable, ROOT / "po/update.py", "--check"], capture_output=True, text=True)
        self.assertEqual(check.returncode, 0, check.stderr)

    def test_entries_are_read(self):
        self.assertGreater(len(list(entries(ROOT / "po/neon-kde-widgets-extra.pot"))), 350)
        self.assertEqual([po.stem for po in LANGUAGES], ["de", "es", "it", "nl"])

    def test_complete(self):
        for po in LANGUAGES:
            self.assertNotIn("#, fuzzy", po.read_text(), po.name)
            self.assertEqual([text for _, text, translation in entries(po) if not translation], [], po.name)

    def test_placeholders(self):
        for po in LANGUAGES:
            for _, text, translation in entries(po):
                with self.subTest(language=po.stem, text=text):
                    self.assertEqual(sorted(re.findall(r"%\d", text)), sorted(re.findall(r"%\d", translation)))

    def test_lengths(self):
        """Narrow columns say in the context how long a text can be."""
        limited = 0
        for po in LANGUAGES:
            for context, text, translation in entries(po):
                if limit := re.search(r"max (\d+) letters", context):
                    limited += 1
                    with self.subTest(language=po.stem, text=text):
                        self.assertLessEqual(len(translation), int(limit[1]), translation)
        self.assertGreater(limited, 0)

    def test_no_markup(self):
        for po in LANGUAGES:
            for _, text, translation in entries(po):
                self.assertNotRegex(translation, r"<\w|&\w+;", f"{po.stem}: {text}")

    def test_problem_codes(self):
        """say() can only translate the codes that po/codes.js lists."""
        listed = set(re.findall(r'N_\("(\w+)"\)', (ROOT / "po/codes.js").read_text()))
        found, words = set(), set()
        for file in SOURCES:
            text = re.sub(r"\b(?:i18n\w*|N_)\([^()]*\)", "", file.read_text())
            words |= set(re.findall(r'"([A-Z][A-Z0-9_]+)"', text))
            found |= set(re.findall(r'"([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)"', text))
        self.assertEqual(found - listed - NO_PROBLEMS, set(), "missing in po/codes.js")
        self.assertEqual(listed - words, set(), "in po/codes.js, but no longer used")


if __name__ == "__main__":
    unittest.main()
