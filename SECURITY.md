# Security

Please report security problems privately, through **Security > Report a vulnerability** on [GitHub](https://github.com/pgaetani/neon-kde-widgets-extra/security), and not in a public issue. Only the latest version gets fixes.

## How the widgets protect you

- Everything from the internet is shown as plain text, so it can't load images or run anything. Links only open if they start with `http://` or `https://`.
- Feeds are downloaded and read in a separate process, with limits on time, size and memory.
- Addresses and names are quoted before they're used in a command.
- The Pi-hole password is kept in KWallet, per address, and only sent to the address it was saved for.
- The visualizer's local port accepts one connection, from its own script, and then closes.
- None of the widgets collect anything. They only contact the services you set up, plus the ones their README names as their source.

## Known limits

These are choices, not bugs. Tell us if one of them matters more than we think.

- **Pi-hole over `http://`:** the password and statistics can be read by others on your network. Use an `https://` address if you don't trust it.
- **Pi-hole password in the settings:** if you choose this instead of KWallet, it's stored unencrypted in Plasma's configuration, like any other setting.
- **Addresses of feeds and services** are visible to other users of the same computer while they're being checked, as arguments of a program, and are stored unencrypted. Don't use ones with a password or key in them.
- **Feeds and web services can redirect** to other `http://` and `https://` addresses, including ones on your own network. The widget only shows headlines, or whether it answered.
- **Accepting self-signed certificates** in Neon Uptime applies to all services in that widget, and means that nobody checks whether it's the real server.
- **Replies from Pi-hole, Transitous, Yahoo Finance, ESPN and Frankfurter** have no size limit. A server that sends gigabytes could make Plasma slow.
- **KWallet** can't tell widgets apart: other programs in your session that call themselves "Neon Pi-hole" can read the same entry once you've allowed it.
