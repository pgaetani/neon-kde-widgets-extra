// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Taken from neon-kde-widgets by sndpkiran.

import QtQuick
import QtQuick.Layouts

// Scrolling history graph: filled area + line, newest sample at the right.
// Optional dashed lines mark the warning / critical levels, and the line
// takes the warning / critical color while the latest sample is past them.
Canvas {
    id: hg
    property var samples: []
    property int length: 60
    property real minValue: 0
    property real maxValue: 100
    property real warnAt: NaN
    property real critAt: NaN
    property real u: 8
    property color primary: "cyan"
    property color warning: "magenta"
    property color critical: "red"

    Layout.fillWidth: true
    Layout.preferredHeight: u * 2.1
    Layout.topMargin: -u * 0.15

    onSamplesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPrimaryChanged: requestPaint()
    onWarningChanged: requestPaint()
    onCriticalChanged: requestPaint()
    onWarnAtChanged: requestPaint()
    onCritAtChanged: requestPaint()
    onMaxValueChanged: requestPaint()

    function rgba(c, a) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
               + Math.round(c.b * 255) + "," + a + ")";
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const w = width, h = height;
        const span = maxValue - minValue;
        const yOf = v => h - Math.max(0, Math.min(1, (v - minValue) / span)) * (h - 1);
        const dashed = (y, color) => {
            ctx.strokeStyle = color;
            ctx.lineWidth = 1;
            for (let x = 0; x < w; x += 6) {
                ctx.beginPath();
                ctx.moveTo(x, y);
                ctx.lineTo(Math.min(w, x + 2), y);
                ctx.stroke();
            }
        };

        for (let q = 1; q < 4; q++)
            dashed(Math.round(h * q / 4) + 0.5, rgba(primary, 0.12));
        if (!isNaN(warnAt) && warnAt > minValue && warnAt < maxValue)
            dashed(Math.round(yOf(warnAt)) + 0.5, rgba(warning, 0.45));
        if (!isNaN(critAt) && critAt > minValue && critAt < maxValue)
            dashed(Math.round(yOf(critAt)) + 0.5, rgba(critical, 0.5));

        const pts = samples;
        if (!pts || pts.length < 2)
            return;
        const last = pts[pts.length - 1];
        const tone = last >= critAt ? critical : last >= warnAt ? warning : primary;
        const step = w / (length - 1);
        const x0 = w - (pts.length - 1) * step;

        ctx.beginPath();
        ctx.moveTo(x0, h);
        for (let i = 0; i < pts.length; i++)
            ctx.lineTo(x0 + i * step, yOf(pts[i]));
        ctx.lineTo(w, h);
        ctx.closePath();
        const g = ctx.createLinearGradient(0, 0, 0, h);
        g.addColorStop(0, rgba(tone, 0.35));
        g.addColorStop(1, rgba(tone, 0.0));
        ctx.fillStyle = g;
        ctx.fill();

        ctx.beginPath();
        for (let i = 0; i < pts.length; i++) {
            const x = x0 + i * step, y = yOf(pts[i]);
            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
        }
        ctx.strokeStyle = rgba(tone, 0.9);
        ctx.lineWidth = Math.max(1, u * 0.1);
        ctx.stroke();
    }
}
