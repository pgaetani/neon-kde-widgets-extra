// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Taken from neon-kde-widgets by sndpkiran.

pragma ComponentBehavior: Bound

import QtQuick

// style: 0 segmented, 1 solid, 2 thin line, 3 gradient
Item {
    id: bar
    property real fraction: NaN      // 0..1, NaN = no data yet
    property real u: 8
    property color tone: "cyan"
    property color primary: "cyan"
    property int style: 0
    // Whole-pixel gaps and segments, so every gap renders the same width
    readonly property int gap: Math.max(1, Math.round(u * 0.14))
    readonly property int pxW: Math.floor(width)
    readonly property int count: {
        const target = Math.max(8, Math.floor((pxW + gap) / (u * 0.6 + gap)));
        let best = target, bestLeft = Infinity;
        for (let c = Math.max(8, target - 2); c <= target + 2; ++c) {
            const left = (pxW - gap * (c - 1)) % c;   // pixels that don't divide evenly
            if (left < bestLeft) { best = c; bestLeft = left; }
        }
        return best;
    }
    readonly property int segSpace: Math.max(0, pxW - gap * (count - 1))
    function segX(i) { return i * gap + Math.floor(i * segSpace / count); }
    readonly property int lit: isNaN(fraction) ? 0
                               : Math.round(Math.max(0, Math.min(1, fraction)) * count)
    readonly property real fillW: isNaN(fraction) ? 0 : Math.round(width * Math.max(0, Math.min(1, fraction)))
    readonly property color track: Qt.rgba(primary.r, primary.g, primary.b, 0.12)
    readonly property color tip: Qt.lighter(tone, 1.35)
    readonly property real lineH: Math.max(2, Math.round(height * 0.35))

    Repeater {
        model: bar.style === 0 ? bar.count : 0
        Rectangle {
            required property int index
            x: bar.segX(index)
            width: bar.segX(index + 1) - x - bar.gap
            height: bar.height
            color: index >= bar.lit ? bar.track
                   : index === bar.lit - 1 ? bar.tip : bar.tone
        }
    }

    Rectangle {
        visible: bar.style === 1 || bar.style === 3
        anchors.fill: parent
        color: bar.track
    }
    Rectangle {
        visible: bar.style === 1
        width: bar.fillW
        height: bar.height
        color: bar.tone
    }
    Rectangle {
        visible: bar.style === 3
        width: bar.fillW
        height: bar.height
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(bar.tone.r, bar.tone.g, bar.tone.b, 0.1) }
            GradientStop { position: 1; color: bar.tone }
        }
    }
    Rectangle {
        visible: (bar.style === 1 || bar.style === 3) && bar.fillW > 0
        x: bar.fillW - width
        width: Math.min(bar.fillW, Math.max(2, Math.round(bar.u * 0.25)))
        height: bar.height
        color: bar.tip
    }

    Rectangle {
        visible: bar.style === 2
        y: (bar.height - height) / 2
        width: bar.width
        height: Math.max(1, Math.round(bar.lineH / 2))
        color: Qt.rgba(bar.primary.r, bar.primary.g, bar.primary.b, 0.25)
    }
    Rectangle {
        visible: bar.style === 2
        y: (bar.height - height) / 2
        width: bar.fillW
        height: bar.lineH
        color: bar.tone
    }
    Rectangle {
        visible: bar.style === 2 && !isNaN(bar.fraction)
        width: bar.height
        height: bar.height
        radius: width / 2
        x: Math.max(0, Math.min(bar.width - width, bar.fillW - width / 2))
        color: bar.tip
    }
}
