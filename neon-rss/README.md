# Neon RSS

Headlines from any number of RSS and Atom feeds as a ticker, with a list of the latest ones below it when there's room.

![Neon RSS with a scrolling headline and a list of the latest ones below it](../docs/images/rss.png)

Needs Python 3 (standard library only). Add your feeds in the widget's settings, each with an optional short name.

- **Order:** random (every headline once before any repeats), in sequence alternating between feeds, in sequence one feed after the other, or newest first.
- **Movement:** continuous scrolling, or one headline at a time, which uses the least power.
- **Mouse:** the ticker pauses under the pointer, and clicking a headline opens the article. In a panel, a click opens the full view and a middle click the article.

Feeds are downloaded and read by a separate low-priority process, [fetch.py](contents/code/fetch.py), never by Plasma itself. Slow, huge or broken feeds therefore can't freeze the desktop: the process gives up on them after 15 seconds, and is ended if it ever hangs. A feed that fails keeps its previous headlines, and the widget shows the reason.

Feed addresses are stored unencrypted and are visible in the system's process list during an update, so take care with private feeds that have a key in the address.

---

Part of [Neon KDE Widgets Extra](../README.md), which explains how to install it.
