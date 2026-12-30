# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Checks of the packages themselves: metadata, settings, versions and what must not be in them."""

import json
import re
import shutil
import socket
import subprocess
import unittest
import zipfile
from collections import defaultdict
from xml.etree import ElementTree

from common import ROOT, WIDGETS

KCFG = "{http://www.kde.org/standards/kcfg/1.0}"
SHARED = ROOT / "shared/ui"
# https://develop.kde.org/docs/plasma/widget/properties/
CATEGORIES = {"Accessibility", "Application Launchers", "Astronomy", "Date and Time", "Development Tools", "Education",
              "Environment and Weather", "Examples", "File System", "Fun and Games", "Graphics", "Language", "Mapping",
              "Multimedia", "Online Services", "System Information", "Utilities", "Windows and Tasks"}
# Settings that widgets without bars or plain numbers leave out, see optionalSetting in NeonCore
OPTIONAL = {"barStyle", "numberStyle", "metricOrder"}


def plugin(widget):
    return json.loads((widget / "metadata.json").read_text())["KPlugin"]


def entries(widget):
    """Name -> (type, default, min, max) of every setting."""
    found = {}
    for entry in ElementTree.parse(widget / "contents/config/main.xml").iter(KCFG + "entry"):
        found[entry.get("name")] = (entry.get("type"), *(entry.findtext(KCFG + k) for k in ("default", "min", "max")))
    return found


def sources(widget):
    """File name -> text of the QML in a widget's package."""
    files = {f.name: f for f in SHARED.glob("*.qml")} | {f.name: f for f in (widget / "contents/ui").glob("*.qml")}
    if not (widget / "contents/ui/metrics.js").exists():
        del files["configOrder.qml"]
    return {name: f.read_text() for name, f in files.items()}


def tracked_files():
    out = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=ROOT,
                         capture_output=True, check=True)
    return [f for name in out.stdout.decode().split("\0") if name and (f := ROOT / name).is_file()]


class Metadata(unittest.TestCase):
    def test_fields(self):
        for widget in WIDGETS:
            with self.subTest(widget.name):
                data = json.loads((widget / "metadata.json").read_text())
                info = data["KPlugin"]
                self.assertEqual(info["Id"], "io.github.pgaetani." + widget.name.replace("-", ""))
                self.assertEqual(data["KPackageStructure"], "Plasma/Applet")
                self.assertRegex(data["X-Plasma-API-Minimum-Version"], r"^6\.\d+$")
                self.assertEqual(info["License"], "GPL-3.0-or-later")
                self.assertIn(info["Category"], CATEGORIES)
                for key in ("Name", "Description", "Icon", "Authors"):
                    self.assertTrue(info[key], key)

    def test_one_version(self):
        versions = {plugin(w)["Version"] for w in WIDGETS}
        self.assertEqual(len(versions), 1, versions)
        self.assertRegex(versions.pop(), r"^\d+\.\d+\.\d+$")

    def test_user_agents(self):
        """Services can see which version asks, and where to find its makers."""
        count = 0
        for file in [*ROOT.glob("neon-*/contents/ui/*"), *ROOT.glob("neon-*/contents/code/*.py")]:
            for name, version, rest in re.findall(r'"[^"\n]*\b(neon-\w+)/([\d.]+\d)([^"\n]*)"', file.read_text()):
                widget = file.relative_to(ROOT).parts[0]
                self.assertEqual((name, version), (widget, plugin(ROOT / widget)["Version"]))
                self.assertIn("+" + plugin(ROOT / widget)["Website"], rest)
                count += 1
        self.assertEqual(count, 5)

    def test_credits(self):
        for widget in [*WIDGETS, ROOT / "template"]:
            info = plugin(widget)
            self.assertEqual(info["OtherContributors"][0]["Name"], "sndpkiran")
            self.assertTrue(info["BugReportUrl"].startswith(info["Website"]))

    def test_packages(self):
        out = subprocess.run([ROOT / "install.sh", "--package", "all"], capture_output=True, text=True, check=True)
        files = [ROOT / line.strip() for line in out.stdout.splitlines()]
        self.assertEqual(len(files), len(WIDGETS))
        for file, widget in zip(files, WIDGETS):
            names = zipfile.ZipFile(file).namelist()
            with self.subTest(file.name):
                for name in ("metadata.json", "LICENSE", "CREDITS.md", "contents/ui/main.qml", "contents/config/main.xml"):
                    self.assertIn(name, names)
                if shutil.which("msgfmt"):
                    self.assertIn(f"contents/locale/nl/LC_MESSAGES/plasma_applet_{plugin(widget)['Id']}.mo", names)
                self.assertEqual("contents/ui/configOrder.qml" in names, (widget / "contents/ui/metrics.js").exists())
                self.assertEqual([n for n in names if re.search(r"__pycache__|\.pyc|~$|README|\.png$", n)], [])

    def test_settings_pages_exist(self):
        for widget in [*WIDGETS, ROOT / "template"]:
            pages = re.findall(r'source: "(\w+\.qml)"', (widget / "contents/config/config.qml").read_text())
            self.assertTrue(pages)
            for page in pages:
                self.assertIn(page, sources(widget), widget.name)


class Settings(unittest.TestCase):
    def test_used_and_declared(self):
        """The QML linter doesn't know the settings, so a misspelt one would go unnoticed."""
        for widget in [*WIDGETS, ROOT / "template"]:
            declared, used, optional, pages = set(entries(widget)), set(), set(), set()
            for text in sources(widget).values():
                used |= set(re.findall(r"(?:Plasmoid\.configuration|(?<![\w.])cfg|root\.cfg)\.(\w+)\b(?!\()", text))
                optional |= set(re.findall(r'optionalSetting\("(\w+)"', text))
                pages |= {k for k in re.findall(r"\bcfg_(\w+)", text) if not k.endswith("Default")}
            with self.subTest(widget.name):
                self.assertEqual(used - declared, set(), "read, but not in main.xml")
                self.assertEqual(pages - declared - OPTIONAL, set(), "on a settings page, but not in main.xml")
                self.assertEqual(declared - used - optional, declared & {"teamName"}, "in main.xml, but never read")
                self.assertLessEqual(optional, OPTIONAL)

    def test_defaults_are_in_range(self):
        for widget in [*WIDGETS, ROOT / "template"]:
            for name, (kind, default, low, high) in entries(widget).items():
                with self.subTest(widget=widget.name, setting=name):
                    if kind == "Int":
                        self.assertLessEqual(int(low or default), int(default))
                        self.assertLessEqual(int(default), int(high or default))
                    elif kind == "Bool":
                        self.assertIn(default, ("true", "false"))
                    elif kind == "Color":
                        self.assertRegex(default, r"^#[0-9a-f]{6}$")

    def test_reset_covers_the_page(self):
        """Each cfg_x on a page with "Reset to Defaults" has a cfg_xDefault and is in settingKeys."""
        for file in [*SHARED.glob("config*.qml"), *ROOT.glob("*/contents/ui/config*.qml")]:
            text = file.read_text()
            keys = re.search(r"settingKeys: \[(.*?)\]", text, re.S)
            if not keys:
                continue
            with self.subTest(str(file.relative_to(ROOT))):
                declared = set(re.findall(r"^    property .*?\bcfg_(\w+)", text, re.M))
                names = {n for n in declared if not n.endswith("Default")}
                self.assertEqual(names, set(re.findall(r'"(\w+)"', keys[1])))
                self.assertEqual({n + "Default" for n in names}, declared - names)

    def test_appearance_is_the_same_everywhere(self):
        reference = entries(ROOT / "template")
        page = (SHARED / "configAppearance.qml").read_text()
        keys = set(re.findall(r'"(\w+)"', re.search(r"settingKeys: \[(.*?)\]", page)[1]))
        for widget in WIDGETS:
            own = entries(widget)
            for key in keys - {"barStyle", "numberStyle", "fontFamily"}:
                self.assertEqual(own[key][0], reference[key][0], f"{widget.name} {key}")
                self.assertEqual(own[key][2:], reference[key][2:], f"{widget.name} {key}")


def items(text, kind):
    """The QML of every item of this kind, a regular expression."""
    for match in re.finditer(rf"(?<![\w.])(?:{kind})\s*\{{", text):
        end, depth = match.end(), 1
        while depth:
            depth += {"{": 1, "}": -1}.get(text[end], 0)
            end += 1
        yield text[match.start():end]


class OutsideText(unittest.TestCase):
    """Qt shows a text that looks like HTML as such, and loads the images in it from anywhere.
    Names of stocks, stops, teams and headlines come from the internet."""

    # Read by a person: numbers, or escaped
    REVIEWED = re.compile(r'pair\.unit|entry\.address\.trim|i18n\(Metrics|i18n\("%1%", Math'
                          r'|twoColors \? "<font color=\\"" \+ row\.trendColor \+ "\\">" \+ escaped\(')
    FIXED = re.compile(r'(?:i18nc?\((?:[^()"]|"[^"]*")*\)|"[^"]*")(?: \})?$')

    def test_plain_text(self):
        count = 0
        for file in [*SHARED.glob("*.qml"), *ROOT.glob("*/contents/ui/*.qml")]:
            text = file.read_text()
            for item in items(text, r"Text|QQC2\.Label|component Label: Text|PlasmaCore\.ToolTipArea"):
                shown = re.search(r"\btext: (.*)", item)
                if shown and self.REVIEWED.match(shown[1]):
                    continue
                if item.startswith("QQC2.Label") and (not shown or self.FIXED.match(shown[1])):
                    continue
                count += 1
                with self.subTest(file=file.name, item=shown and shown[1]):
                    self.assertIn("textFormat: Text.PlainText", item)
        self.assertGreater(count, 40)

    def test_tooltips(self):
        for widget in [*WIDGETS, ROOT / "template"]:
            self.assertIn("toolTipTextFormat: Text.PlainText", (widget / "contents/ui/main.qml").read_text(), widget.name)

    def test_controls(self):
        """Buttons and lists can't be told to show plain text: NeonConfigPage.plain() takes care of it."""
        ours = re.compile(r"i18n\(|leagues\.|page\.(plain|choices|modeNames)"
                          r"|\w*(presets|choices|ranges|periods|keys)\b", re.I)
        for file in [*SHARED.glob("config*.qml"), *ROOT.glob("neon-*/contents/ui/config*.qml")]:
            text = file.read_text()
            for item in items(text, r"QQC2\.(?:ItemDelegate|ComboBox|Button|ToolButton|CheckBox|RadioButton)"):
                shown = re.search(r"\b(?:text|model): (.*)", item)
                with self.subTest(file=file.name, item=shown and shown[1]):
                    self.assertTrue(shown is None or ours.search(shown[1]), "can this come from outside?")


class Documentation(unittest.TestCase):
    @staticmethod
    def anchors(file):
        """The names GitHub gives to the headings of a page."""
        text = re.sub(r"^```.*?^```", "", file.read_text(), flags=re.S | re.M)
        titles = re.findall(r"^#+ (.*)$", text, re.M)
        return {re.sub(r"[^\w\- ]", "", title.lower()).replace(" ", "-") for title in titles}

    def test_links(self):
        """Links and pictures within the repository exist."""
        count = 0
        for file in (f for f in tracked_files() if f.suffix == ".md"):
            for link in re.findall(r'\]\(([^)\s]+)\)|(?:src|href)="([^"]+)"', file.read_text()):
                path, _, anchor = (link[0] or link[1]).partition("#")
                if "://" in path:
                    continue
                count += 1
                with self.subTest(file=str(file.relative_to(ROOT)), link=path + "#" + anchor):
                    target = (file.parent / path).resolve() if path else file
                    self.assertTrue(target.exists())
                    if anchor:
                        self.assertIn(anchor, self.anchors(target))
        self.assertGreater(count, 30)

    def test_every_widget_has_a_page(self):
        readme = (ROOT / "README.md").read_text()
        for widget in WIDGETS:
            self.assertIn(f"{widget.name}/README.md", readme)
            self.assertTrue((widget / "README.md").exists(), widget.name)

    def test_pictures_have_no_metadata(self):
        """Screenshot programs write the time, their name and sometimes more into a picture."""
        pictures = [f for f in tracked_files() if f.suffix == ".png"]
        self.assertTrue(pictures)
        for file in pictures:
            data, at, kinds = file.read_bytes(), 8, set()
            while at < len(data):
                kinds.add(data[at + 4:at + 8].decode())
                at += 12 + int.from_bytes(data[at:at + 4], "big")
            self.assertEqual(kinds & {"tEXt", "zTXt", "iTXt", "eXIf", "tIME"}, set(), file.name)


class Privacy(unittest.TestCase):
    """The repository is public: nothing in it may describe the system it was made on."""

    PATTERNS = {
        "home folder": re.compile(r"/home/(?!user\b)\w+"),
        "private address": re.compile(r"\b(?:192\.168|10\.\d+|172\.(?:1[6-9]|2\d|3[01]))\.\d+\.\d+\b"),
        "e-mail address": re.compile(r"\b[\w.+-]+@(?!example\.)(?!users\.noreply\.github\.com)(?:[\w-]+\.)+[a-z]{2,}\b"),
        "private key": re.compile(r"BEGIN [A-Z ]*PRIVATE KEY"),
        "token": re.compile(r"\b(?:ghp|gho|github_pat|glpat|xox[bp]|AKIA)[-_A-Za-z0-9]{12,}"),
    }

    def test_nothing_personal(self):
        found = defaultdict(list)
        host = socket.gethostname()
        for file in tracked_files():
            if file.name in ("LICENSE", "GPL-3.0-or-later.txt", "test_packages.py"):
                continue
            try:
                text = file.read_text()
            except UnicodeDecodeError:
                continue
            for name, pattern in self.PATTERNS.items():
                found[name] += [f"{file.relative_to(ROOT)}: {m}" for m in pattern.findall(text)]
            if len(host) > 5 and re.search(rf"\b{re.escape(host)}\b", text) and host != "localhost":
                found["host name"].append(str(file.relative_to(ROOT)))
        self.assertEqual({k: v for k, v in found.items() if v}, {})


if __name__ == "__main__":
    unittest.main()
