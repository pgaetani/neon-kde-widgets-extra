// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts

// Two series over the last hours in one graph: a line, and bars in the accent
// color. Both use the same scale, starting at 0.
ColumnLayout {
    id: timeline

    property var points: []              // [{ time (unix, middle of the slot), line, bar }], oldest first
    property real slot: 1800             // seconds covered by one point
    property int hours: 24
    property string lineTitle
    property string barTitle
    property real u: 8
    property color primary: "cyan"
    property color accent: "magenta"
    property string fontFamily: "monospace"

    Layout.fillWidth: true
    spacing: u * 0.2

    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: "T-" + timeline.hours + "H // " + timeline.lineTitle
            textFormat: Text.PlainText
            font.family: timeline.fontFamily
            font.pixelSize: timeline.u * 0.7
            color: Qt.rgba(timeline.primary.r, timeline.primary.g, timeline.primary.b, 0.85)
        }
        Text {
            text: timeline.barTitle
            textFormat: Text.PlainText
            font.family: timeline.fontFamily
            font.pixelSize: timeline.u * 0.7
            color: Qt.rgba(timeline.accent.r, timeline.accent.g, timeline.accent.b, 0.85)
        }
    }

    Canvas {
        id: graph
        Layout.fillWidth: true
        Layout.preferredHeight: timeline.u * 4.2

        readonly property var inputs: [timeline.points, timeline.u, timeline.primary, timeline.accent, timeline.fontFamily]
        onInputsChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        function css(c, a) {
            return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
                   + Math.round(c.b * 255) + "," + a + ")";
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const pts = timeline.points || [];
            const w = width, range = timeline.hours * 3600;
            const fontPx = Math.max(1, Math.round(timeline.u * 0.66));
            ctx.font = fontPx + "px \"" + timeline.fontFamily + "\"";
            const labelH = fontPx * 1.5;            // hour labels along the bottom
            const plotTop = fontPx * 1.4;           // room for the peak label
            const plotH = height - labelH - plotTop;
            const baseY = Math.round(plotTop + plotH) + 0.5;
            const clampLabel = (x, tw) => Math.min(Math.max(0, x - tw / 2), w - tw);

            if (pts.length > 1) {
                const end = pts[pts.length - 1].time;
                const xOf = p => w - (end - p.time) / range * w;
                const peak = pts.reduce((a, b) => b.line > a.line ? b : a);
                const scale = Math.max(peak.line, 1e-6);
                const yOf = v => plotTop + plotH * (1 - v / scale);
                const barW = Math.max(1, timeline.slot / range * w * 0.55);

                ctx.fillStyle = css(timeline.accent, 0.5);
                for (const p of pts)
                    if (p.bar > 0)
                        ctx.fillRect(xOf(p) - barW / 2, yOf(p.bar), barW, baseY - yOf(p.bar));

                ctx.beginPath();
                pts.forEach((p, i) => { if (i === 0) ctx.moveTo(xOf(p), yOf(p.line)); else ctx.lineTo(xOf(p), yOf(p.line)); });
                ctx.strokeStyle = css(timeline.primary, 0.95);
                ctx.lineWidth = Math.max(1, timeline.u * 0.12);
                ctx.stroke();

                if (peak.line > 0) {
                    ctx.fillStyle = css(timeline.primary, 1);
                    ctx.fillRect(xOf(peak) - 2, yOf(peak.line) - 2, 4, 4);
                    const label = peak.line.toFixed(peak.line < 10 ? 1 : 0);
                    ctx.fillText(label, clampLabel(xOf(peak), ctx.measureText(label).width), yOf(peak.line) - fontPx * 0.5);
                }
            }

            // baseline + hour ticks
            ctx.fillStyle = css(timeline.primary, 0.25);
            ctx.fillRect(0, baseY, w, 1);
            ctx.fillStyle = css(timeline.primary, 0.8);
            const quarter = timeline.hours / 4;
            const skip = w / 4 < ctx.measureText("-18H").width * 2 ? 2 : 1;
            for (let i = 0; i <= 4; i++) {
                const x = w * i / 4;
                ctx.fillRect(Math.min(x, w - 1), baseY - 3, 1, 3);
                if (i % skip !== 0)
                    continue;
                const label = i === 4 ? i18nc("time on a graph, max 5 letters", "NOW") : "-" + (timeline.hours - i * quarter) + "H";
                ctx.fillText(label, clampLabel(x, ctx.measureText(label).width), baseY + fontPx * 1.2);
            }
        }
    }
}
