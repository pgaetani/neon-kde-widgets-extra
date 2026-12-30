# Publishing

For whoever maintains this repository. Contributors don't need this.

## Before the first push

1. Check what becomes public: `git log --format='%an <%ae>' | sort -u` shows the names and email addresses in the history.
2. Create an empty repository `neon-kde-widgets-extra` on GitHub, without a README or license, then:

   ```sh
   git remote add origin https://github.com/pgaetani/neon-kde-widgets-extra.git
   git push -u origin main
   ```

3. In the repository's settings:
   - **Advanced Security:** turn on private vulnerability reporting (`SECURITY.md` sends people there), secret scanning with push protection, and Dependabot alerts.
   - **Actions > General:** workflow permissions *Read repository contents*, and approval for all outside contributors.
   - **Rules:** protect `main` against force pushes and deletion, and require the CI checks for pull requests. Protect tags `v*` too, because a tag makes a release.
4. Wait for the CI to pass.

## A release

All widgets share one version, and the tests check that it's the same everywhere.

1. Set the new version, here from 0.1.0 to 0.2.0:

   ```sh
   git grep -lF 0.1.0 -- 'neon-*' template | xargs sed -i 's/0\.1\.0/0.2.0/g'
   ```

2. In `CHANGELOG.md`, rename `## [Unreleased]` to `## [0.2.0] - <date>`. Its text becomes the release notes.
3. Run `tests/lint.sh`, `tests/run.sh` and `tests/smoke.sh`, and commit as `chore(release): 0.2.0`.
4. `git tag v0.2.0 && git push origin main v0.2.0`

GitHub then runs the tests and makes a **draft** release with a `.plasmoid` file per widget and `SHA256SUMS`. Install one or two of them, and publish the draft by hand.

To make the same files yourself, run `.github/release.sh v0.2.0`. They end up in `dist/`.

## KDE Store

The store ([store.kde.org](https://store.kde.org)) is where **Add Widgets > Get New Widgets** finds its widgets. There's no official way to upload from a script, so this is done by hand.

### Once per widget

1. Make an account and log in.
2. Add a product for each widget: people install them one at a time, and Plasma installs one package per product. Choose the category for **Plasma 6 widgets**; the ones for Plasma 5 don't show up in Plasma 6.
3. Fill in the name, description, license (GPL-3.0-or-later), source link and pictures.
4. Mark it as based on another work where the form allows it, and link to [neon-kde-widgets](https://github.com/sndpkiran/neon-kde-widgets). The description says so in any case.
5. Under **Files**, upload the widget's `.plasmoid` from the GitHub release, so that both are the same file.
6. Test it: **Get New Widgets**, search for the name, install, add it to the desktop.

A listing is public as soon as you publish it; nobody reviews it first. The exact names of the fields may differ from the above, since the form is only visible after logging in.

### For every release

Upload the new `.plasmoid` under **Files** of each product, remove the old one, and set the product's version to the same number. Plasma compares it to tell people about an update.

### Worth knowing

- **Never change a widget's `Id`** after publishing it. Plasma would see a different widget, and people would lose their settings.
- Pi-hole is a registered trademark. The listing says that the widget is unofficial, and shouldn't use the Pi-hole logo.
- Stocks and Standings use services of Yahoo and ESPN that aren't officially offered to other programs, and can stop working without notice. The listings say so.

