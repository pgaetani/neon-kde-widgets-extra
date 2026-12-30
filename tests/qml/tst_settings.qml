// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import "../../build/neon-pihole/contents/ui/metrics.js" as Metrics

// The settings pages, from the assembled widgets in build/ (tests/run.sh makes them)
Item {
    id: root
    width: 700
    height: 700

    // Plasma provides these to every widget; files loaded from here find them in this one
    function i18n(text, ...values) { return values.reduce((t, v, i) => t.replace("%" + (i + 1), v), text); }
    function i18nc(context, text, ...values) { return i18n(text, ...values); }
    function i18np(one, many, n, ...values) { return i18n(n === 1 ? one : many, n, ...values); }

    Component { id: loading; Loader { anchors.fill: parent } }

    function pageOf(test, widget, page, settings) {
        const loader = test.createTemporaryObject(loading, root);
        loader.setSource("../../build/" + widget + "/contents/ui/" + page + ".qml", settings ?? {});
        test.compare(loader.status, Loader.Ready);
        return loader.item;
    }
    function all(item, test) {
        return [].concat(test(item) ? [item] : [], ...Array.from(item.children).map(c => all(c, test)));
    }
    function find(item, test) {
        if (test(item))
            return item;
        for (const child of item.children) {
            const found = find(child, test);
            if (found)
                return found;
        }
        return null;
    }

    TestCase {
        name: "SettingsPages"
        when: windowShown

        function test_loads_data() {
            return [
                ["neon-departures", "configStops"], ["neon-forex", "configRates"], ["neon-pihole", "configMetrics"],
                ["neon-pihole", "configOrder"], ["neon-pihole", "configAppearance"], ["neon-rss", "configFeeds"],
                ["neon-rss", "configTicker"], ["neon-standings", "configLeague"], ["neon-stocks", "configStocks"],
                ["neon-uptime", "configServices"], ["neon-visualizer", "configVisualizer"]
            ].map(p => ({ tag: p.join("/"), widget: p[0], page: p[1] }));
        }
        function test_loads(data) { verify(root.pageOf(this, data.widget, data.page)); }

        // Screen readers read these; fields in a form get theirs from the label next to them
        function test_fields_named(data) {
            const page = root.pageOf(this, data.widget, data.page, {
                configStops: { cfg_stops: [JSON.stringify({ id: "x", name: "Central", lat: 1, lon: 2 })] },
                configStocks: { cfg_stocks: ["ABC"] }
            }[data.page]);
            // Without the inputs that are part of a spin box or a combo box
            let checked = 0;
            for (const field of root.all(page, i => i.placeholderText !== undefined && i.parent.from === undefined
                                                    && i.parent.model === undefined)) {
                verify(field.Accessible.name || field.Accessible.labelledBy || field.Kirigami.FormData.label,
                       "no name: " + field.placeholderText);
                checked++;
            }
            compare(checked, { configStops: 4, configStocks: 3, configRates: 2, configFeeds: 2, configServices: 2,
                               configMetrics: 2 }[data.page] ?? 0);
        }
        function test_fields_named_data() { return test_loads_data(); }

        // A reply can come after the page is closed; tests/run.sh fails on the errors that would give
        function test_closed_early_data() {
            return [["neon-departures", "configStops"], ["neon-stocks", "configStocks"], ["neon-forex", "configRates"]]
                .map(p => ({ tag: p.join("/"), widget: p[0], page: p[1] }));
        }
        function test_closed_early(data) {
            const page = root.pageOf(this, data.widget, data.page);
            page.search?.("somewhere");
            page.parent.source = "";
            wait(200);
        }
    }

    TestCase {
        name: "OrderPage"
        when: windowShown

        readonly property var keys: Metrics.list.map(m => m.key)
        function handleOf(page, n) {
            const list = root.find(page, i => i.moveDisplaced !== undefined && i.count !== undefined);
            verify(list);
            tryCompare(list, "count", keys.length);
            tryVerify(() => list.itemAtIndex(n) !== null);
            return root.find(list.itemAtIndex(n), i => i.listItem !== undefined && i.listView !== undefined);
        }

        function test_drag() {
            const page = root.pageOf(this, "neon-pihole", "configOrder");
            const handle = handleOf(page, 0);
            verify(handle);
            wait(50);
            // Positions in the window: the handle itself moves along
            const start = handle.mapToItem(root, handle.width / 2, handle.height / 2), row = handle.listItem.height;
            mousePress(root, start.x, start.y);
            for (let i = 1; i <= 20; i++)
                mouseMove(root, start.x, start.y + row * i * 0.1, 10);
            mouseRelease(root, start.x, start.y + row * 2);
            const now = page.cfg_metricOrder.split(",");
            compare(now.length, keys.length);
            verify(now[0] !== keys[0], "still first: " + now);
        }
    }

    Component { id: fakeWallet; FakeWallet {} }
    TestCase {
        name: "PiholePassword"
        when: windowShown

        property var wallet
        property var page
        property var field
        // What Plasma does with the page's settings when they're applied
        function apply() { page.saveConfig(); }
        function start(settings, state) {
            wallet = createTemporaryObject(fakeWallet, root, state ?? {});
            page = root.pageOf(this, "neon-pihole", "configMetrics", Object.assign({ cfg_address: "http://one" }, settings));
            page.store.wallet = wallet;
            page.store.opening = false;          // of the real one, which isn't there
            field = root.find(page, i => i.echoMode !== undefined && i.echoMode !== TextInput.Normal && i.placeholderText !== undefined);
            verify(field);
        }
        function type(text) {
            field.forceActiveFocus();
            tryCompare(field, "activeFocus", true);
            field.selectAll();
            keyClick(Qt.Key_Delete);
            for (const c of text)
                keyClick(c);
        }

        function test_saved() {
            start({});
            type("secret");
            tryCompare(page.store, "handle", 7);
            apply();
            compare(wallet.entries["http://one/api"], "secret");
            compare(page.cfg_password, "");
            verify(page.cfg_passwordSaved > 0);
            verify(!page.failed);
        }
        function test_wallet_refused() {
            start({}, { allows: false });
            type("secret");
            tryCompare(page.store, "refused", true);
            apply();
            verify(page.failed);
            compare(page.cfg_password, "");      // not in the settings without asking
            compare(page.cfg_passwordSaved, 0);
        }
        function test_in_settings() {
            start({ cfg_passwordInSettings: true });
            type("secret");
            apply();
            compare(page.cfg_password, "secret");
            compare(wallet.calls, []);
        }
        function test_untouched() {
            start({ cfg_passwordSaved: 5 }, { entries: { "http://one/api": "secret" } });
            apply();
            compare(page.cfg_passwordSaved, 5);
            compare(wallet.entries["http://one/api"], "secret");
        }
        function test_removed() {
            start({ cfg_passwordSaved: 5 }, { entries: { "http://one/api": "secret" } });
            type("x");
            tryCompare(page.store, "handle", 7);
            keyClick(Qt.Key_Backspace);
            apply();
            compare(page.cfg_passwordSaved, 0);
            compare(Object.keys(wallet.entries), []);
        }
    }
}
