# Contributing

Bug reports, fixes and translations are welcome. For a new widget or a larger change, please open an issue first.

## Reporting a bug

Say which widget, your Plasma version (`plasmashell --version`) and distribution, and what `journalctl --user -b -u plasma-plasmashell | grep -i neon` shows. Leave out addresses, passwords and anything else you don't want to be public. Report security problems as described in [SECURITY.md](SECURITY.md) instead.

## Making a change

```sh
./preview.sh rss            # try a widget without installing it
tests/run.sh                # all tests; needs Qt 6's qmltestrunner and Python 3
```

- Code used by several widgets goes in `shared/ui/`. Never edit `build/`, which is generated.
- A new setting needs an entry in `main.xml`, a `cfg_` property with its default on the settings page, and its name in `settingKeys`. The tests check that they match.
- Text from the internet is untrusted: show it with `textFormat: Text.PlainText`, pass it to commands only through `CommandSource.quote`, and open links only if they start with `http://` or `https://`.
- Wrap texts that people read in `i18n("…")`, with double quotes.
- New files need the two SPDX lines at the top, like the existing ones.
- Commit messages follow [Conventional Commits](https://www.conventionalcommits.org), for example `fix(rss): keep headlines while a feed is down`.

By contributing you agree to license your work under GPL-3.0-or-later.
