# Neon KDE Widgets Extra

Extra desktop monitors in the style of [neon-kde-widgets](https://github.com/sndpkiran/neon-kde-widgets) by sndpkiran, with the same appearance options: Panel and Holo styles, bar styles, color presets, glow, scanlines, scan band, fonts, history graphs, alert colors and metric order.

Requires KDE Plasma 6. The original widgets are not needed, and both sets can be installed side by side.

## Widgets

| Widget | What it shows |
|---|---|
| **[Neon Pi-hole](neon-pihole/)** | Live Pi-hole 6 statistics: blocking status and last blocked domain, queries per minute, share blocked and cached, a 24-hour graph, clients, blocklist size |
| **[Neon RSS](neon-rss/)** | Headlines from any number of RSS and Atom feeds as a ticker, with a list of the latest ones below it when there's room |
| **[Neon Forex](neon-forex/)** | Exchange rates of any currency pairs, each with its change and a history graph; EUR to USD, CNY and RUB by default |
| **[Neon Stocks](neon-stocks/)** | Prices of stocks, indexes, funds and crypto, each with its change and a history graph |
| **[Neon Departures](neon-departures/)** | A live departure board for train, tram, metro, bus and ferry stops, with delays, platforms and cancellations |
| **[Neon Standings](neon-standings/)** | The table of a football league or cup, with an optional team to follow |
| **[Neon Uptime](neon-uptime/)** | Whether your servers and services are up, with response times, uptime percentages and a history graph |
| **[Neon Visualizer](neon-visualizer/)** | A live audio spectrum of whatever is playing, as bars, a wave or a ring |

### Neon Pi-hole

Set the address and, if your Pi-hole has one, an app password in the widget's settings. The password is kept in KWallet, and only ever sent to the address it was entered for. If you don't use KWallet, you can choose to keep it unencrypted in Plasma's settings instead. While there's no connection the widget shows `NO SIGNAL` and the reason, such as `// OFFLINE`, `// WRONG_PASSWORD` or `// KWALLET_LOCKED`; for the last one, right-click the widget and choose **Open KWallet**.

### Neon RSS

Needs Python 3 (standard library only). Add your feeds in the widget's settings, each with an optional short name.

- **Order:** random (every headline once before any repeats), in sequence alternating between feeds, in sequence one feed after the other, or newest first.
- **Movement:** continuous scrolling, or one headline at a time, which uses the least power.
- **Mouse:** the ticker pauses under the pointer, and clicking a headline opens the article. In a panel, a click opens the full view and a middle click the article.

Feeds are downloaded and read by a separate low-priority process, [fetch.py](neon-rss/contents/code/fetch.py), never by Plasma itself. Slow, huge or broken feeds therefore can't freeze the desktop: the process gives up on them after 15 seconds, and is ended if it ever hangs. A feed that fails keeps its previous headlines, and the widget shows the reason.

Feed addresses are stored unencrypted and are visible in the system's process list during an update, so take care with private feeds that have a key in the address.

### Neon Forex

Add, remove and reorder currency pairs in the widget's settings, using three-letter codes such as `EUR` and `USD`. The graphs cover 7 to 365 days, and the change next to each rate is since the day before or over that whole period.

The rates come from [Frankfurter](https://frankfurter.dev), a free service that needs no account or key. It combines the reference rates of central banks, which change about once a day, so they are not live market prices. The only thing sent to it is which currencies you follow and the graph's period.

### Neon Stocks

Search for stocks, indexes, funds, futures and crypto by name or symbol in the widget's settings, and give them a shorter name if you like. The graphs cover one day to five years, by default the year to date, and the change next to each price is since the previous close or over that whole period.

- **Exchange:** shown below the name, to tell apart the same stock on several exchanges.
- **Rising and falling:** the arrow and percentage take a color of your choice for each.
- **Break-even:** give a stock a break-even price and its price takes the rising color above it and the falling color below it. Enter it in the currency the widget shows; `GBp` is pence. It is stored unencrypted in Plasma's configuration and never sent anywhere.

The prices come from Yahoo Finance and need no account or key. Depending on the exchange they can be 15 minutes or more behind, so don't trade on them. Yahoo doesn't officially offer this data to other programs: it is meant for personal use, and can change or stop working without notice. It receives the symbols you follow and the text of your searches. While every market you follow is closed, the widget updates at most every 15 minutes.

### Neon Departures

Search for stations and stops in the widget's settings. All of them share one board, soonest departure first. For each stop you can choose:

- **Types, lines and final stop:** for example only trams, only lines `2, 12`, or `IC` for every intercity.
- **Stops nearby:** a station and the tram or bus stops outside it are often separate, so a stop can include everything within 100 to 500 m.
- **Time to get there:** departures you can't reach anymore are left out.

Times are the planned ones, with the delay in minutes next to them. Minutes until departure are dimmed when they come from the timetable only, and take the warning color when it's time to go. Narrow widgets leave out columns. In a panel, the widget shows the next departures and a click opens the board.

The data comes from [Transitous](https://transitous.org), a free community-run service that needs no account or key, and [its sources](https://transitous.org/sources/); stops and places are © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. It was made with the Netherlands in mind, but covers many other countries too. The service is for non-commercial, open-source use and has no uptime guarantee. It receives the stops you follow and the text of your searches, so it can tell roughly where you travel.

### Neon Standings

Pick one of about 125 competitions in the widget's settings: leagues from 39 countries, women's leagues, and club and national team cups with a group stage. For several tables, add the widget more than once.

- **Following a team:** its row is highlighted. When the table doesn't fit, the widget shows the top and puts your team on the last line.
- **Columns:** played, won, drawn, lost, goals for and against, goal difference and points. Narrow widgets leave out columns.
- **Colored edge:** green for places that qualify or promote, red for relegation, paler for playoffs and blue for other places, such as the smaller cups.
- **Groups:** competitions with several groups or conferences show your team's, or one of your choice. The arrows switch between them.

In a panel, the widget shows the place and points of your team, or of the leader, and a click opens the table.

The data comes from ESPN and needs no account or key. ESPN doesn't officially offer it to other programs, so it can change or stop working without notice. It receives which competition you follow, not which team. Leagues it doesn't keep up to date are left out, such as those of Switzerland, Poland, Czechia, Croatia and South Korea. The list is in [leagues.js](neon-standings/contents/ui/leagues.js).

### Neon Uptime

Needs Python 3 (standard library only), and the `ping` command for services checked by ping. Add your services in the widget's settings, each with an optional name. The address decides how one is checked:

| Address | Check |
|---|---|
| `https://example.org/page` | Loads the page. Error codes from 400 count as down, except 401 and 403: a service that asks for a login works |
| `example.org:22` | Connects to the TCP port |
| `example.org` or `192.0.2.1` | Ping |

- **Graph:** one block per part of the last 3 hours, 24 hours, 7 days or 30 days, red as far as checks failed and dim where there were none. Point at a block for its time, uptime and response time.
- **Last check:** its age is in the header, and below each graph if there's room. Point at a service for the exact times. "Check Now" in the right-click menu doesn't wait for the next one.
- **Down:** a service counts as down after two failed tries in a row, and moves to the top of the list. In a panel, the widget shows how many services are up and the first one that's down.
- **Web pages** open with a click on the name.

Checks only run while the widget does: while your computer is off or asleep nothing is recorded, and uptime is the share of checks that succeeded. While it has no network, failures don't count.

The checks run in a separate process, [check.py](neon-uptime/contents/code/check.py), so an unresponsive server can't freeze the desktop. It keeps about a month of history in `~/.local/state/neon-uptime/`, which stays when you remove the widget. Addresses are stored unencrypted there and in Plasma's configuration, and are visible in the system's process list during a check, so don't use ones with a password or key in them.

### Neon Visualizer

Needs [cava](https://github.com/karlstav/cava) with PipeWire support, Python 3 (standard library only) and Qt WebSockets (`qt6-websockets` on Arch). If one is missing the widget shows `NO SIGNAL` and which one, such as `// CAVA_MISSING`.

- **Shape and style:** bars, a smooth wave (both also mirrored) or a ring, each segmented, solid, as a thin line or with a gradient (the bar style in Appearance). Colors go from the neon to the accent color by loudness or by frequency.
- **Direction:** bars and waves can start from the bottom, top, left or right. Left and right suit a widget that is taller than it is wide, and vertical panels.
- **Sound:** follows the default output, or listens to one output or microphone of your choice. In stereo the bass is in the middle, with left and right on either side.
- **Power:** drawing stops during silence, and a lower frame rate or turning off the glow makes it lighter.

[stream.py](neon-visualizer/contents/code/stream.py) runs cava and passes the bar heights to the widget over a local connection that only it can use. No sound is stored or sent anywhere. The idea comes from [plasma-audio-visualizer](https://github.com/luisbocanegra/plasma-audio-visualizer) by luisbocanegra.

## Make a widget

```sh
./new-widget.sh battery "Neon Battery" "Battery health and charge"
./preview.sh battery        # run it in a window, no install or restart
./install.sh battery        # install or update it, then restart Plasma
```

A new widget starts with two working example metrics, one from a KDE sensor and one from a command. Replace them in these files:

| File in `neon-<name>/contents/` | Holds |
|---|---|
| `ui/metrics.js` | The metrics: key, names, whether they show in a panel |
| `ui/main.qml` | Where the data comes from, and what each metric displays |
| `ui/configMetrics.qml` | The settings page: what to show, alert levels, update interval |
| `config/main.xml` | Every setting and its default |

The icon, category and author are in `metadata.json`. New widgets get a neutral author; run `NEON_AUTHOR="Your Name" ./new-widget.sh …` to use your own.

Plugin IDs start with `io.github.pgaetani`. If you publish widgets of your own, set `NEON_ID_PREFIX` to a name you own first, such as `io.github.<your account>`: changing an ID later means adding the widget to the desktop again.

### Data sources

- `SensorSource`: anything KDE's System Monitor knows. List the IDs with `kstatsviewer --list`.
- `CommandSource`: the output of any shell command. Wrap commands that can hang in `timeout 5 …`.

### Kinds of metric

Set `kind` in `metrics.js`:

- `bar` (default): a value with a scale, optionally with a live history graph.
- `number`: a plain number. Its look is picked in Appearance: leader dots, digit cells or plate.
- `switch`: an on/off state.
- `chart`: two series over the last hours in one graph. Left out when the widget is too small for it.

The fields a metric can return are documented at the top of `shared/ui/NeonCore.qml`.

When a data source fails completely, set `offlineText` on `NeonCore` (e.g. to `neon.say("OFFLINE")`) to replace the metrics with the `NO SIGNAL` screen.

### Widgets that aren't a list of metrics

Use your own view as `fullRepresentation` in `main.qml`, and put its contents in a `NeonFrame` (with a `NeonHeader` if you like) to keep the look and the appearance options. `neon-rss`, `neon-departures`, `neon-standings` and `neon-uptime` are examples. Such widgets can leave `metricOrder`, `barStyle` and `numberStyle` out of `main.xml`.

If users make their own list of metrics, build `metricInfo` from a setting instead of `metrics.js`, as `neon-forex` and `neon-stocks` do.

## Layout

```
shared/ui/      code used by every widget: frame, views, bars, graphs, Appearance and Order pages
template/       what new-widget.sh copies
neon-*/         the widgets; install.sh finds them by itself
build/          complete packages, generated
```

Plasma packages can't share files, so `install.sh` and `preview.sh` merge `shared/ui/` with the widget's own files into `build/`. Install from there, not from `neon-*/` directly. A widget file with the same name as a shared one replaces it.

`./install.sh --help` lists the other options (`all`, `--remove`, `--list`, `--build`).

## License

[GPL-3.0-or-later](LICENSE), like the original.

## Credits

Built on [Neon KDE Widgets](https://github.com/sndpkiran/neon-kde-widgets) by sndpkiran, which the look, the shared code, the settings and the installer are based on. This is an independent project: it isn't made or endorsed by sndpkiran, KDE, or the services the widgets use. See [CREDITS.md](CREDITS.md) for all sources.
