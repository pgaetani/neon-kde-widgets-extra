#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Bring the translations up to date with the texts in the widgets. Needs gettext.

    po/update.py            after changing a text, or a translation
    po/update.py --check    only say whether that's needed
    po/update.py --new sv   start a new language

It collects all texts in po/neon-kde-widgets-extra.pot, merges them into every po/*.po, and
puts the translated descriptions in the widgets' metadata.json. install.sh compiles the
translations into each package.
"""

import argparse
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PO = ROOT / "po"
POT = PO / "neon-kde-widgets-extra.pot"
HEADER = """# Translations of Neon KDE Widgets Extra.
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later
"""


def run(*command, **options):
    return subprocess.run(command, cwd=ROOT, check=True, text=True, capture_output=True, **options).stdout


def metadata():
    return sorted(ROOT.glob("neon-*/metadata.json"))


def template():
    """The .pot file's contents."""
    files = sorted(str(f.relative_to(ROOT)) for d in [*ROOT.glob("neon-*"), ROOT / "shared"]
                   for f in d.rglob("*") if f.suffix in (".qml", ".js"))
    descriptions = "\n".join(
        f"i18nc({json.dumps('description of ' + p['Name'], ensure_ascii=False)}, "
        f"{json.dumps(p['Description'], ensure_ascii=False)})"
        for p in (json.loads(f.read_text())["KPlugin"] for f in metadata()))
    out = run("xgettext", "--from-code=UTF-8", "--language=JavaScript", "--kde", "--sort-by-file", "--no-wrap",
              "--add-location=file", "--add-comments=i18n:", "--package-name=neon-kde-widgets-extra",
              "--msgid-bugs-address=https://github.com/pgaetani/neon-kde-widgets-extra/issues",
              "--keyword", "--keyword=i18n:1", "--keyword=i18nc:1c,2", "--keyword=i18np:1,2",
              "--keyword=i18ncp:1c,2,3", "--keyword=N_:1", "--output=-", *files, "po/codes.js", "-",
              input=descriptions)
    out = re.sub(r"\A(#.*\n)+", HEADER, out)
    out = re.sub(r'"(POT-Creation-Date|Language-Team): .*\n', "", out)
    return out.replace("#: standard input", "#: metadata.json")


def merge(po, pot):
    """The .po file's contents with the texts of the template."""
    out = run("msgmerge", "--quiet", "--no-wrap", "--sort-by-file", "--no-fuzzy-matching", "--add-location=file",
              str(po), str(pot))
    return run("msgattrib", "--no-obsolete", "--no-wrap", "-", input=out)


def translated(po, contexts):
    """Text of the given (context, text) pairs in this language, as far as translated."""
    with tempfile.TemporaryDirectory() as folder:
        mo = Path(folder, "x.mo")
        run("msgfmt", "-o", str(mo), str(po))
        import gettext
        with mo.open("rb") as file:
            catalog = gettext.GNUTranslations(file)
    return {text: found for context, text in contexts
            if (found := catalog.pgettext(context, text)) != text}


def with_descriptions(file, languages):
    data = json.loads(file.read_text())
    plugin = data["KPlugin"]
    changed = {}
    for key, value in plugin.items():
        if re.match(r"Description\[", key):
            continue
        changed[key] = value
        if key == "Description":
            pair = ("description of " + plugin["Name"], value)
            for po in languages:
                found = translated(po, [pair])
                if found:
                    changed[f"Description[{po.stem}]"] = found[value]
    data["KPlugin"] = changed
    return json.dumps(data, indent=4, ensure_ascii=False) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--new", metavar="LANGUAGE")
    args = parser.parse_args()

    outdated = []

    def put(file, contents):
        if not file.exists() or file.read_text() != contents:
            outdated.append(str(file.relative_to(ROOT)))
            if not args.check:
                file.write_text(contents)

    pot = template()
    put(POT, pot)
    if args.new:
        run("msginit", "--no-translator", "--no-wrap", f"--locale={args.new}", f"--input={POT}",
            f"--output-file={PO / args.new}.po")
    with tempfile.NamedTemporaryFile("w", suffix=".pot") as fresh:
        fresh.write(pot)
        fresh.flush()
        languages = sorted(PO.glob("*.po"))
        for po in languages:
            put(po, merge(po, fresh.name))
    for file in metadata():
        put(file, with_descriptions(file, languages))

    if args.check and outdated:
        sys.exit("Run po/update.py: out of date are " + ", ".join(outdated))
    print("Updated: " + ", ".join(outdated) if outdated else "Everything is up to date")


if __name__ == "__main__":
    main()
