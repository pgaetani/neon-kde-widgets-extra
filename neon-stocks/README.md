# Neon Stocks

Prices of stocks, indexes, funds and crypto, each with its change and a history graph.

![Neon Stocks with an index and three stocks, their change and a graph for each](../docs/images/stocks.png)

Search for stocks, indexes, funds, futures and crypto by name or symbol in the widget's settings, and give them a shorter name if you like. The graphs cover one day to five years, by default the year to date, and the change next to each price is since the previous close or over that whole period.

- **Exchange:** shown below the name, to tell apart the same stock on several exchanges.
- **Rising and falling:** the arrow and percentage take a color of your choice for each.
- **Break-even:** give a stock a break-even price and its price takes the rising color above it and the falling color below it. Enter it in the currency the widget shows; `GBp` is pence. It is stored unencrypted in Plasma's configuration and never sent anywhere.

The prices come from Yahoo Finance and need no account or key. Depending on the exchange they can be 15 minutes or more behind, so don't trade on them. Yahoo doesn't officially offer this data to other programs: it is meant for personal use, and can change or stop working without notice. It receives the symbols you follow and the text of your searches. While every market you follow is closed, the widget updates at most every 15 minutes.

---

Part of [Neon KDE Widgets Extra](../README.md), which explains how to install it.
