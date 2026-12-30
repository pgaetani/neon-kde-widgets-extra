# Neon Pi-hole

Live Pi-hole 6 statistics: blocking status and last blocked domain, queries per minute, share blocked and cached, a 24-hour graph, clients, blocklist size.

![Neon Pi-hole with blocking status, queries per minute, shares blocked and cached, a 24-hour graph, clients and blocklist size](../docs/images/pihole.png)

Set the address and, if your Pi-hole has one, an app password in the widget's settings. The password is kept in KWallet, and only ever sent to the address it was saved for. If you don't use KWallet, you can choose to keep it unencrypted in Plasma's settings instead. While there's no connection the widget shows `NO SIGNAL` and the reason, such as `// OFFLINE`, `// WRONG_PASSWORD` or `// KWALLET_LOCKED`; for the last one, right-click the widget and choose **Open KWallet**.

It works with Pi-hole 6 or newer, not with version 5. Over `http://` the password and statistics can be read by others on your network, so use an `https://` address if you don't trust it.

This widget isn't made or endorsed by Pi-hole, which is a registered trademark of Pi-hole LLC.

---

Part of [Neon KDE Widgets Extra](../README.md), which explains how to install it.
