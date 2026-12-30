# Neon KDE Widgets Extra

[![CI](https://img.shields.io/github/actions/workflow/status/pgaetani/neon-kde-widgets-extra/ci.yml?branch=main&label=CI&style=for-the-badge)](https://github.com/pgaetani/neon-kde-widgets-extra/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/pgaetani/neon-kde-widgets-extra?label=release&color=ff2bd6&style=for-the-badge)](https://github.com/pgaetani/neon-kde-widgets-extra/releases)
[![KDE Plasma 6](https://img.shields.io/badge/KDE%20Plasma-6-1d99f3?logo=kdeplasma&logoColor=white&style=for-the-badge)](https://kde.org/plasma-desktop/)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-8a2be2?style=for-the-badge)](LICENSE)

Eight neon widgets for the KDE Plasma 6 desktop and panels: Pi-hole, news, exchange rates, stocks, departures, football tables, uptime and sound.

![All eight widgets on a purple desktop](docs/images/group.png)

They extend [neon-kde-widgets](https://github.com/sndpkiran/neon-kde-widgets) by sndpkiran and share its look and appearance settings. You don't need the originals, and both sets can be installed side by side.

## Widgets

| | |
|---|---|
| <a href="neon-pihole/README.md"><img src="docs/images/pihole.png" width="300" alt="Neon Pi-hole with blocking status, queries per minute, shares blocked and cached, a 24-hour graph, clients and blocklist size"></a> | **[Neon Pi-hole](neon-pihole/README.md)**<br>Live Pi-hole 6 statistics: blocking status and last blocked domain, queries per minute, share blocked and cached, a 24-hour graph, clients, blocklist size |
| <a href="neon-rss/README.md"><img src="docs/images/rss.png" width="300" alt="Neon RSS with a scrolling headline and a list of the latest ones below it"></a> | **[Neon RSS](neon-rss/README.md)**<br>Headlines from any number of RSS and Atom feeds as a ticker, with a list of the latest ones below it when there's room |
| <a href="neon-forex/README.md"><img src="docs/images/forex.png" width="300" alt="Neon Forex with three currency pairs, their change and a graph for each"></a> | **[Neon Forex](neon-forex/README.md)**<br>Exchange rates of any currency pairs, each with its change and a history graph; EUR to USD, CNY and RUB by default |
| <a href="neon-stocks/README.md"><img src="docs/images/stocks.png" width="300" alt="Neon Stocks with an index and three stocks, their change and a graph for each"></a> | **[Neon Stocks](neon-stocks/README.md)**<br>Prices of stocks, indexes, funds and crypto, each with its change and a history graph |
| <a href="neon-departures/README.md"><img src="docs/images/departures.png" width="300" alt="Neon Departures with trains from Berlin Hbf, their delays and platforms"></a> | **[Neon Departures](neon-departures/README.md)**<br>A live departure board for train, tram, metro, bus and ferry stops, with delays, platforms and cancellations |
| <a href="neon-standings/README.md"><img src="docs/images/standings.png" width="300" alt="Neon Standings with the table of the Premier League"></a> | **[Neon Standings](neon-standings/README.md)**<br>The table of a football league or cup, with an optional team to follow |
| <a href="neon-uptime/README.md"><img src="docs/images/uptime.png" width="300" alt="Neon Uptime with four services, one of them down, and a history of each"></a> | **[Neon Uptime](neon-uptime/README.md)**<br>Whether your servers and services are up, with response times, uptime percentages and a history graph |
| <a href="neon-visualizer/README.md"><img src="docs/images/visualizer.png" width="300" alt="Neon Visualizer with a spectrum of segmented bars"></a> | **[Neon Visualizer](neon-visualizer/README.md)**<br>A live audio spectrum of whatever is playing, as bars, a wave or a ring |

Each widget's page explains its settings.

## Looks

![The same widgets in other colors and styles, and in a panel at the top of the screen](docs/images/styles.png)

Every widget has the same **Appearance** page: a solid panel or a hologram on your wallpaper, six color presets or your own colors, glow, scanlines, opacity and font, and for widgets with bars or plain numbers how those look. In a panel a widget shrinks to the essentials, and a click opens the full view.

## Install

You need KDE Plasma 6. It's tested on Arch Linux and Debian 13. Some widgets need a little more:

| Widget | Needs |
|---|---|
| Neon RSS | Python 3 |
| Neon Uptime | Python 3, and `ping` for services checked that way |
| Neon Visualizer | Python 3, [cava](https://github.com/karlstav/cava) with PipeWire support, and Qt WebSockets: `qt6-websockets` on Arch, `qml6-module-qtwebsockets` on Debian and Ubuntu |

### From a release

1. Download the `.plasmoid` files you want from [Releases](https://github.com/pgaetani/neon-kde-widgets-extra/releases).
2. Install each one:

   ```sh
   kpackagetool6 -t Plasma/Applet -i neon-rss-*.plasmoid
   ```

   To update a widget later, use `-u` instead of `-i`, then log out and back in.
3. Right-click the desktop, choose **Add Widgets…** and search for "neon".

### From source

```sh
git clone https://github.com/pgaetani/neon-kde-widgets-extra.git
cd neon-kde-widgets-extra
./install.sh            # asks which ones; also updates them
```

It installs for your user only, and asks before it restarts Plasma. `./install.sh all` takes all of them, `./install.sh -r rss` removes one, and `./install.sh --help` lists the rest. Install `gettext` first if you want the widgets in another language than English.

## Privacy

There's no tracking, and no account or key is needed. The widgets only contact these services, and only if you use the widget:

| Widget | Contacts | Which learns, besides your IP address |
|---|---|---|
| Neon Pi-hole | Your own Pi-hole | Nothing new |
| Neon RSS | The sites of your feeds | That you follow the feed |
| Neon Forex | [Frankfurter](https://frankfurter.dev) | Your currency pairs and the period of the graph |
| Neon Stocks | Yahoo Finance | The symbols you follow and your searches |
| Neon Departures | [Transitous](https://transitous.org) | The stops you follow and your searches, so roughly where you travel |
| Neon Standings | ESPN | The competition you follow, not the team |
| Neon Uptime | The services you list | That you check them |
| Neon Visualizer | Nobody | |

Yahoo and ESPN don't officially offer their data to other programs, so Neon Stocks and Neon Standings can stop working without notice.

The Pi-hole password is kept in KWallet. Other settings, such as the addresses of your feeds and services, are stored unencrypted in Plasma's configuration. [SECURITY.md](SECURITY.md) has the details and the known limits.

## Languages

English, Dutch, German, Italian and Spanish, following your system's language. The translations haven't been checked by native speakers yet, so [corrections are very welcome](CONTRIBUTING.md#translating).

## Troubleshooting

- **`NO SIGNAL`:** the word below it is the reason, for example `OFFLINE`, `WRONG_PASSWORD` or `CAVA_MISSING`. The widget keeps trying by itself.
- **The widget isn't in the list, or an update doesn't show:** log out and back in, or run `systemctl --user restart plasma-plasmashell`.
- **It uses too much power:** turn off the glow and the moving scan band in Appearance. For Neon RSS, choose one headline at a time, and for Neon Visualizer a lower frame rate.
- **Anything else:** see what this prints, and [open an issue](https://github.com/pgaetani/neon-kde-widgets-extra/issues). Remove addresses and names from it first.

  ```sh
  journalctl --user -b -u plasma-plasmashell | grep -i neon
  ```

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) is about bug reports, changes and translations, and [docs/DEVELOPING.md](docs/DEVELOPING.md) explains how to make a neon widget of your own.

## Credits and license

Built on [Neon KDE Widgets](https://github.com/sndpkiran/neon-kde-widgets) by sndpkiran, which the look, the shared code, the settings and the installer are based on. Stops and places in Neon Departures are © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. [CREDITS.md](CREDITS.md) lists all sources.

This is an independent project: it isn't made or endorsed by sndpkiran, KDE, or the services the widgets use.

License: [GPL-3.0-or-later](LICENSE), like the original.
