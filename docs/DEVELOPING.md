# Making a widget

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

`./install.sh --help` lists the other options (`all`, `--remove`, `--list`, `--build`, `--package`).

## Adding it to this repository

Please open an issue first. On top of the rules in [CONTRIBUTING.md](../CONTRIBUTING.md), a new widget needs:

- a `README.md` in its folder and a row in the [main one](../README.md), with a picture in `docs/images/`. Leave personal data out of the picture, and remove its metadata, for example with `magick in.png -strip out.png`;
- its texts in the translations: run `po/update.py`, then fill in the new ones in `po/*.po`;
- what it contacts, in the privacy table and in `CREDITS.md`.

`tests/run.sh` finds new widgets by itself, and fails while the first two are missing.
