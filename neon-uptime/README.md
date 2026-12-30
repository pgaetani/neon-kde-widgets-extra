# Neon Uptime

Whether your servers and services are up, with response times, uptime percentages and a history graph.

![Neon Uptime with four services, one of them down, and a history of each](../docs/images/uptime.png)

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

The checks run in a separate process, [check.py](contents/code/check.py), so an unresponsive server can't freeze the desktop. It keeps about a month of history in `~/.local/state/neon-uptime/`, which stays when you remove the widget. Addresses are stored unencrypted there and in Plasma's configuration, and are visible in the system's process list during a check, so don't use ones with a password or key in them.

---

Part of [Neon KDE Widgets Extra](../README.md), which explains how to install it.
