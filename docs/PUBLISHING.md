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

1. Log in, and open **Add Product** from your products page. Make a product for each widget: people install them one at a time, and Plasma installs one package per product.
2. Fill in **Basics**. Fields that aren't in this table stay empty.

   | Field | What to enter |
   | --- | --- |
   | Product Name | The widget's name, such as `Neon Pi-hole` |
   | Category | Search for `plasma 6` and choose the one from the store texts. It has to be under **Plasma 6 Extensions**, because Plasma only looks there |
   | Product Description | The widget's summary, its text and the common ending, from [Store texts](#store-texts), with an empty line between them |
   | Version | The version of the release, without `v`: `0.1.0` |
   | Link to Source/Code | `https://github.com/pgaetani/neon-kde-widgets-extra` |
   | Product Original or Modification | **Mod**, because the widgets are built on Neon KDE Widgets |
   | License | **GPLv3**. The form has no "GPLv3 or later"; the common ending of the description gives the exact license |
   | Tags | From the store texts. A tag can't contain spaces |
   | Product Logo | The widget's own picture |
   | Gallery Pictures | The widget's own picture, then [styles.png](images/styles.png) and [group.png](images/group.png). At most 5, of 5 MB each |
   | Link to your product homepage | The widget's page: `https://github.com/pgaetani/neon-kde-widgets-extra/tree/main/neon-pihole` |

   The form wants the source link to show who made the original and under which license. The readme and [CREDITS.md](../CREDITS.md) do that.
3. **Next** already creates the product on the store, so don't start over with a second one if something goes wrong after it: look under **Products** first.
4. Leave **Settings** as it is.
5. Under **Files**, accept the terms and use **Add File(s)** to upload the widget's `.plasmoid` from the GitHub release, so that both are the same file. Not **Add URL**. Then enter the version in the file's row.
6. **Save**, and check the product's page: the line breaks and lists in the description, the pictures and the file.
7. Test it: **Get New Widgets**, search for the name, install, add it to the desktop.

Do one widget completely, including the test, before you add the others.

### For every release

In each product, use **Update** in the file's row under **Files** to replace the old `.plasmoid` with the new one. Then set the version in that row and the one under **Basics** to the new number. Plasma compares it to tell people about an update.

### Worth knowing

- **Never change a widget's `Id`** after publishing it. Plasma would see a different widget, and people would lose their settings.
- Pi-hole is a registered trademark. The listing says that the widget is unofficial, and shouldn't use the Pi-hole logo.
- Stocks and Standings use services of Yahoo and ESPN that aren't officially offered to other programs, and can stop working without notice. The listings say so.

## Store texts

The form has no field for the summary, so it's the first line of the description.

The same for every widget:

- **End of the description:**

  ```text
  Has the same appearance settings as the other neon widgets: a solid panel or a hologram, color presets, glow, scanlines and font. Also works in panels. In English, Dutch, German, Italian and Spanish.

  Based on Neon KDE Widgets by sndpkiran (https://github.com/sndpkiran/neon-kde-widgets), with the same look. An independent project, not made or endorsed by sndpkiran or KDE.

  License: GPL-3.0-or-later
  Source, help and bug reports: https://github.com/pgaetani/neon-kde-widgets-extra
  ```

### Neon Pi-hole

- **Summary:** Live statistics of your Pi-hole, in neon
- **Category:** Plasma 6 Monitoring
- **Tags:** pihole, dns, adblock, network, monitor
- **Picture:** [pihole.png](images/pihole.png)

```text
Shows what your Pi-hole is doing, live:

- Whether blocking is on, and the last blocked domain
- Queries per minute, with a graph
- The share of queries that was blocked and cached
- The last 24 hours in one graph
- Active clients and the size of the blocklist

Choose which ones you want, and in what order. The password is kept in KWallet.

Needs Pi-hole 6. This is an unofficial widget: it isn't made or endorsed by Pi-hole, which is a registered trademark of Pi-hole LLC.
```

### Neon RSS

- **Summary:** Headlines from your RSS and Atom feeds as a neon ticker
- **Category:** Plasma 6 Applets
- **Tags:** rss, atom, news, feed, ticker
- **Picture:** [rss.png](images/rss.png)

```text
Your feeds as a ticker, with a list of the latest headlines below it when there's room.

- Any number of RSS and Atom feeds, each with a short name of your choice
- Random order, by feed or newest first
- Continuous scrolling, or one headline at a time
- Pauses under the pointer, and a click opens the article

Needs Python 3.
```

### Neon Forex

- **Summary:** Exchange rates with their change and history
- **Category:** Plasma 6 Applets
- **Tags:** currency, exchange-rate, forex, money
- **Picture:** [forex.png](images/forex.png)

```text
Exchange rates of any currency pairs, each with its change and a graph of the last 7 to 365 days.

The rates come from Frankfurter (frankfurter.dev), which combines the reference rates of central banks. They change about once a day, so they aren't live market prices. No account needed.
```

### Neon Stocks

- **Summary:** Stocks, indexes, funds and crypto with history graphs
- **Category:** Plasma 6 Applets
- **Tags:** stocks, shares, finance, crypto, ticker
- **Picture:** [stocks.png](images/stocks.png)

```text
Prices of stocks, indexes, funds, futures and crypto, each with its change and a graph of one day to five years.

- Search by name or symbol
- Your own colors for rising and falling
- A break-even price per stock

The prices come from Yahoo Finance and can be 15 minutes or more behind, so don't trade on them. Yahoo doesn't officially offer this data to other programs, so the widget can stop working without notice. It isn't made or endorsed by Yahoo. No account needed.
```

### Neon Departures

- **Summary:** A live departure board for trains, trams, metros, buses and ferries
- **Category:** Plasma 6 Applets
- **Tags:** train, bus, tram, public-transport, timetable
- **Picture:** [departures.png](images/departures.png)

```text
The next departures from your stops, with delays, platforms and cancellations.

- Several stops on one board, also those nearby
- Only the types, lines and destinations you want
- Leaves out departures you can't reach anymore

The data comes from Transitous (transitous.org), a free community-run service that covers many countries. Stops and places are © OpenStreetMap contributors. No account needed.
```

### Neon Standings

- **Summary:** The table of your football league or cup
- **Category:** Plasma 6 Applets
- **Tags:** football, soccer, sports, league, table
- **Picture:** [standings.png](images/standings.png)

```text
The table of one of about 125 football competitions: leagues from 39 countries, women's leagues, and club and national team cups.

- Follow a team, which stays visible when the table doesn't fit
- Colored edges for qualification, promotion and relegation
- Switch between groups

The data comes from ESPN, which doesn't officially offer it to other programs, so the widget can stop working without notice. It isn't made or endorsed by ESPN. No account needed.
```

### Neon Uptime

- **Summary:** Whether your servers and services are up, with history
- **Category:** Plasma 6 Monitoring
- **Tags:** uptime, server, monitor, ping, network
- **Picture:** [uptime.png](images/uptime.png)

```text
Checks your servers and services, and shows which ones are up.

- Loads a web page, connects to a port or pings, depending on the address
- Response times, uptime percentages and a graph of the last 3 hours to 30 days
- Services that are down move to the top

Checks only run while the widget does. Needs Python 3, and ping for services checked that way.
```

### Neon Visualizer

- **Summary:** The sound that's playing, as neon bars, a wave or a ring
- **Category:** Plasma 6 Multimedia
- **Tags:** audio, music, visualizer, spectrum, cava
- **Picture:** [visualizer.png](images/visualizer.png)

```text
A live spectrum of whatever is playing.

- Bars, a smooth wave or a ring; segmented, solid, as a thin line or with a gradient
- From any side, also mirrored
- Follows the default output, or listens to one output or microphone
- Stops drawing during silence

Needs cava with PipeWire support, Python 3 and Qt WebSockets (qt6-websockets on Arch, qml6-module-qtwebsockets on Debian and Ubuntu). No sound is stored or sent anywhere.
```
