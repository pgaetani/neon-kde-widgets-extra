// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import "playlist.js" as Playlist

// One line of headlines, either scrolling by or shown one at a time.
// Only the few headlines on screen exist as items, however many there are in total.
Item {
    id: strip

    required property var host           // the NeonCore
    required property var ticker         // the settings, see main.qml
    property var feeds: []
    property real pixelSize: 16
    property bool active: true           // on screen
    // Headlines open with a left click; in a panel that opens the popup instead
    property int openButton: Qt.LeftButton

    signal clicked()

    readonly property bool scrolling: ticker.motion === 0
    readonly property bool running: active && visible && width > 0 && list.length > 0
    readonly property bool paused: hover.hovered && ticker.pauseOnHover
    readonly property real gap: pixelSize * 1.2

    implicitHeight: Math.ceil(metrics.height)
    clip: true

    FontMetrics {
        id: metrics
        font.family: strip.host.fontFamily
        font.bold: true
        font.pixelSize: Math.max(1, strip.pixelSize)
    }

    // ---------- what comes next ----------
    property var list: []
    property int position: 0             // in list, of the next headline
    property string lastId: ""           // headline taken last

    function arrange() {
        const newest = list.length ? Playlist.id(list[0]) : "";
        list = Playlist.arrange(feeds, ticker.order);
        // Carry on after the last headline, but start over for breaking news
        const sameTop = list.length > 0 && Playlist.id(list[0]) === newest;
        const random = ticker.order === Playlist.RANDOM;
        position = random || (ticker.order === Playlist.NEWEST && !sameTop) ? 0
                 : list.findIndex(i => Playlist.id(i) === lastId) + 1;
    }
    function next() {
        if (position >= list.length) {
            position = 0;
            if (ticker.order === Playlist.RANDOM) {
                list = Playlist.shuffled(list);
                if (list.length > 1 && Playlist.id(list[0]) === lastId)
                    list = list.slice(1).concat([list[0]]);      // not twice in a row
            }
        }
        const item = list[position++];
        lastId = Playlist.id(item);
        return item;
    }

    onFeedsChanged: {
        arrange();
        if (list.length === 0 || belt.count === 0)
            restart();
    }
    Connections {
        target: strip.ticker
        function onOrderChanged() { strip.arrange(); strip.restart(); }
        function onMotionChanged() { strip.restart(); }
    }
    onRunningChanged: if (running && belt.count === 0) restart()
    Component.onCompleted: { arrange(); restart(); }

    function restart() {
        show.stop();
        belt.clear();
        row.x = scrolling ? width : 0;
        row.opacity = 1;
        if (!scrolling && running)
            showNext();
    }
    function add() {
        const item = next();
        belt.append({ headline: item.title, link: item.link, time: item.time, source: item.source });
    }

    ListModel { id: belt }

    // ---------- scrolling ----------
    function advance(seconds) {
        // After a stall (e.g. suspend) carry on where it was instead of leaping ahead
        row.x -= ticker.speed * pixelSize * Math.min(seconds, 0.1);
        const first = headlines.itemAt(0);
        if (first && first.width > 0 && row.x + first.width + gap < 0) {
            row.x += first.width + gap;
            belt.remove(0);
        }
        // At most one new headline per frame
        if (belt.count === 0 || (belt.count < 40 && row.x + row.width < width + pixelSize * 4))
            add();
    }
    readonly property bool moving: running && scrolling && !paused
    FrameAnimation {
        running: strip.moving && strip.ticker.smooth
        onTriggered: strip.advance(frameTime)
    }
    // Fewer redraws than following the screen's refresh rate
    Beat {
        property real last: 0
        every: 33
        running: strip.moving && !strip.ticker.smooth
        onRunningChanged: last = Date.now()
        onTriggered: {
            const now = Date.now();
            strip.advance(Math.max(0, now - last) / 1000);
            last = now;
        }
    }

    // ---------- one at a time ----------
    function showNext() {
        if (list.length === 0)
            return;
        belt.clear();
        add();
        row.x = 0;
        show.start();
    }
    readonly property real overflow: Math.max(0, row.width - width)
    SequentialAnimation {
        id: show
        paused: running && (strip.paused || !strip.running)
        onFinished: if (!strip.scrolling) strip.showNext()

        ParallelAnimation {
            NumberAnimation { target: row; property: "opacity"; from: 0; to: 1; duration: 250 }
            NumberAnimation { target: row; property: "rise"; from: 1; to: 0; duration: 250; easing.type: Easing.OutCubic }
        }
        PauseAnimation { duration: strip.ticker.dwell * 500 }
        // Too long to fit: scroll to its end
        ScriptAction {
            script: {
                reveal.to = -strip.overflow;
                reveal.duration = strip.overflow / Math.max(1, strip.ticker.speed * strip.pixelSize) * 1000;
            }
        }
        NumberAnimation { id: reveal; target: row; property: "x"; easing.type: Easing.InOutSine }
        PauseAnimation { duration: strip.ticker.dwell * 500 }
        NumberAnimation { target: row; property: "opacity"; to: 0; duration: 200 }
    }

    // ---------- drawing ----------
    Row {
        id: row
        property real rise: 0
        y: Math.round((strip.height - height) / 2) + rise * strip.pixelSize * 0.6
        spacing: strip.gap

        Repeater {
            id: headlines
            model: belt

            // Feeds are untrusted: always plain text, or Qt would act on HTML in them
            Row {
                id: entry
                required property string headline
                required property string link
                required property real time
                required property string source
                spacing: strip.pixelSize * 0.5

                Text {
                    visible: strip.ticker.showSource && text !== ""
                    anchors.baseline: title.baseline
                    text: entry.source.toUpperCase()
                    textFormat: Text.PlainText
                    renderType: Text.QtRendering         // the native one can't move in fractions of a pixel
                    font.family: strip.host.fontFamily
                    font.pixelSize: Math.max(1, strip.pixelSize * 0.7)
                    font.letterSpacing: strip.pixelSize * 0.05
                    color: strip.host.accent
                }
                Text {
                    id: title
                    text: entry.headline
                    textFormat: Text.PlainText
                    renderType: Text.QtRendering
                    font.family: strip.host.fontFamily
                    font.bold: true
                    font.pixelSize: Math.max(1, strip.pixelSize)
                    color: mouse.containsMouse && entry.link ? Qt.lighter(strip.host.primary, 1.5) : strip.host.primary

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: strip.openButton
                        cursorShape: entry.link ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: strip.ticker.open(entry.link)
                    }
                }
                Text {
                    visible: strip.ticker.showAge && text !== ""
                    anchors.baseline: title.baseline
                    text: Playlist.age(entry.time, strip.ticker.now)
                    textFormat: Text.PlainText
                    renderType: Text.QtRendering
                    font.family: strip.host.fontFamily
                    font.pixelSize: Math.max(1, strip.pixelSize * 0.7)
                    color: strip.host.withAlpha(strip.host.primary, 0.6)
                }
                Text {
                    visible: strip.scrolling
                    anchors.baseline: title.baseline
                    text: "//"
                    textFormat: Text.PlainText
                    renderType: Text.QtRendering
                    font.family: strip.host.fontFamily
                    font.pixelSize: Math.max(1, strip.pixelSize)
                    color: strip.host.withAlpha(strip.host.accent, 0.6)
                }
            }
        }
    }

    HoverHandler { id: hover }
}
