# Neon Departures

A live departure board for train, tram, metro, bus and ferry stops, with delays, platforms and cancellations.

![Neon Departures with trains from Berlin Hbf, their delays and platforms](../docs/images/departures.png)

Search for stations and stops in the widget's settings. All of them share one board, soonest departure first. For each stop you can choose:

- **Types, lines and final stop:** for example only trams, only lines `2, 12`, or `IC` for every intercity.
- **Stops nearby:** a station and the tram or bus stops outside it are often separate, so a stop can include everything within 100 to 500 m.
- **Time to get there:** departures you can't reach anymore are left out.

Times are the planned ones, with the delay in minutes next to them. Minutes until departure are dimmed when they come from the timetable only, and take the warning color when it's time to go. Narrow widgets leave out columns. In a panel, the widget shows the next departures and a click opens the board.

The data comes from [Transitous](https://transitous.org), a free community-run service that needs no account or key, and [its sources](https://transitous.org/sources/); stops and places are © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. It was made with the Netherlands in mind, but covers many other countries too. The service is for non-commercial, open-source use and has no uptime guarantee. It receives the stops you follow and the text of your searches, so it can tell roughly where you travel.

---

Part of [Neon KDE Widgets Extra](../README.md), which explains how to install it.
