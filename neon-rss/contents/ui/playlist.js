// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// Order of the headlines. Keep in step with the list in configTicker.qml.
var RANDOM = 0, ALTERNATE = 1, BY_SOURCE = 2, NEWEST = 3;

// Settings keep each feed as "url name"; URLs can't contain spaces.
function parseFeed(line) {
    const match = String(line).trim().match(/^(\S*)\s*(.*)$/);
    return { url: match[1], name: match[2] };
}

function shuffled(list) {
    const l = list.slice();
    for (let i = l.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        [l[i], l[j]] = [l[j], l[i]];
    }
    return l;
}

function id(item) { return item.link || item.title; }

// feeds: [{ items: [{ title, link, time, source }] }] -> one list in the given order,
// without the headlines that several feeds have in common
function arrange(feeds, order) {
    const all = [];
    if (order === ALTERNATE) {
        const longest = Math.max(0, ...feeds.map(f => f.items.length));
        for (let i = 0; i < longest; i++)
            for (const f of feeds)
                if (i < f.items.length)
                    all.push(f.items[i]);
    } else {
        for (const f of feeds)
            all.push(...f.items);
    }
    const seen = new Set();
    const list = all.filter(item => !seen.has(id(item)) && seen.add(id(item)));
    return order === RANDOM ? shuffled(list)
         : order === NEWEST ? list.sort((a, b) => b.time - a.time) : list;
}

function age(time, now) {
    if (!(time > 0))
        return "";
    const minutes = Math.max(0, now / 1000 - time) / 60;
    return minutes < 1 ? "NOW" : minutes < 60 ? Math.floor(minutes) + "M"
         : minutes < 48 * 60 ? Math.floor(minutes / 60) + "H" : Math.floor(minutes / 1440) + "D";
}
