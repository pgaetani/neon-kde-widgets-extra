// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// The spectrum itself. A picture of all bars at full length is painted once; while
// music plays only plain rectangles move, as a mask that reveals parts of it. That
// keeps the segments and color fades cheap at any frame rate.
Item {
    id: spectrum

    required property var host           // the NeonCore
    required property var source         // the AudioSource
    property int layout: 0               // 0 bars, 1 mirrored bars, 2 ring, 3 wave, 4 mirrored wave
    property int coloring: 0             // 0 by level, 1 by frequency, 2 one color
    property bool showPeaks: true
    property real u: 10

    readonly property int style: host.barStyle       // see SegmentBar
    readonly property bool segmented: style === 0
    readonly property bool line: style === 2
    readonly property bool ring: layout === 2
    readonly property bool wave: layout >= 3
    readonly property bool mirrored: layout === 1 || layout === 4
    readonly property bool curve: line || wave       // one shape across all bands, without gaps

    // ---- bands: neighbors are merged where there's no room for all of them ----
    readonly property real room: ring ? 2 * Math.PI * innerRadius : width
    readonly property int merge: Math.max(1, Math.ceil(source.bands * 3 / Math.max(1, room)))
    readonly property int count: Math.ceil(source.bands / merge)
    readonly property var values: merged(source.values)
    readonly property var peaks: showPeaks ? merged(source.peaks) : []
    function merged(list) {
        if (merge === 1)
            return list;
        const result = [];
        for (let i = 0; i < list.length; i += merge)
            result.push(Math.max(...list.slice(i, i + merge)));
        return result;
    }

    // ---- geometry, in whole pixels so that all bars and gaps look the same ----
    readonly property real pitch: room / count
    readonly property int gap: Math.max(1, Math.round(Math.min(pitch * 0.3, u * 0.25)))
    readonly property real thickness: ring ? Math.max(1, pitch - gap) : Math.max(1, Math.floor(pitch) - gap)
    // Spreads the pixels that are left over, instead of leaving them at one side
    function barX(i) { return Math.round(i * (width + gap) / count); }
    function barWidth(i) { return barX(i + 1) - barX(i) - gap; }

    readonly property real outerRadius: Math.min(width, height) / 2
    readonly property real innerRadius: outerRadius * 0.5
    readonly property real foot: mirrored ? Math.floor(height / 2) : height
    readonly property real reach: Math.max(1, ring ? outerRadius - innerRadius : foot)   // of a full bar

    readonly property int segGap: Math.max(1, Math.round(u * 0.14))
    readonly property int segments: Math.max(3, Math.floor((reach + segGap) / (Math.max(2, Math.round(u * 0.4)) + segGap)))
    readonly property real segPitch: (reach + segGap) / segments
    function segStart(n) { return Math.round(n * segPitch); }

    function lengthOf(value) {
        const v = Math.max(0, Math.min(1, value || 0));
        return segmented ? segStart(Math.round(v * segments)) : v * reach;
    }
    // Mono starts at the top; stereo has the bass at the top and the highs at the bottom
    function angleOf(i) { return (i + 0.5 - (source.stereo ? count / 2 : 0)) * 360 / count - 90; }

    // ---- colors ----
    function blend(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }
    function colorOf(band, level) {
        const pos = (band + 0.5) / count;
        const t = coloring === 0 ? Math.max(0, (level - 0.35) / 0.65)
                : coloring === 1 ? (source.stereo ? Math.abs(pos * 2 - 1) : pos) : 0;
        const c = blend(host.primary, host.accent, t);
        return style === 3 ? Qt.rgba(c.r, c.g, c.b, 0.1 + 0.9 * level) : c;
    }

    // Paints every bar at full length. fill(band, level) gives the color.
    function paintBars(ctx, fill) {
        const paintBar = (band, thick) => {
            if (segmented) {
                for (let n = 0; n < segments; ++n) {
                    ctx.fillStyle = fill(band, (n + 0.5) / segments);
                    ctx.fillRect(segStart(n), 0, segStart(n + 1) - segStart(n) - segGap, thick);
                }
            } else {
                const fade = ctx.createLinearGradient(0, 0, reach, 0);
                for (let n = 0; n <= 10; ++n)
                    fade.addColorStop(n / 10, fill(band, n / 10));
                ctx.fillStyle = fade;
                ctx.fillRect(0, 0, reach, thick);
            }
        };
        for (let i = 0; i < count; ++i) {
            // Along the bar is always +x here. A curve needs a picture without gaps.
            if (ring) {
                const thick = curve ? pitch * outerRadius / innerRadius + 1 : thickness;
                ctx.save();
                ctx.translate(width / 2, height / 2);
                ctx.rotate(angleOf(i) * Math.PI / 180);
                ctx.translate(innerRadius, -thick / 2);
                paintBar(i, thick);
                ctx.restore();
                continue;
            }
            const thick = barWidth(i) + (curve ? gap : 0);
            for (const up of mirrored ? [-1, 1] : [-1]) {
                ctx.save();
                ctx.transform(0, up, 1, 0, barX(i), foot);
                paintBar(i, thick);
                ctx.restore();
            }
        }
    }

    // Everything the two pictures depend on
    readonly property string look: [width, height, u, count, layout, style, coloring, source.stereo,
                                    host.primary, host.accent].join()
    onLookChanged: { track.requestPaint(); lit.requestPaint(); }

    // ---- the unlit bars ----
    Canvas {
        id: track
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const faint = spectrum.host.withAlpha(spectrum.host.primary, spectrum.segmented ? 0.1 : 0.06);
            if (!spectrum.curve || spectrum.segmented)
                spectrum.paintBars(ctx, () => faint);
            ctx.strokeStyle = spectrum.host.withAlpha(spectrum.host.primary, 0.3);
            ctx.lineWidth = 1;
            ctx.beginPath();
            if (spectrum.ring) {
                ctx.arc(width / 2, height / 2, Math.max(1, spectrum.innerRadius - spectrum.u * 0.4), 0, 2 * Math.PI);
            } else if (spectrum.curve) {
                const y = Math.min(height - 0.5, spectrum.foot + 0.5);
                ctx.moveTo(0, y);
                ctx.lineTo(width, y);
            }
            ctx.stroke();
        }
    }

    // ---- the lit bars, and the mask that shows as much of them as there is sound ----
    Canvas {
        id: lit
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            spectrum.paintBars(ctx, spectrum.colorOf);
        }
    }
    ShaderEffectSource {
        id: litTexture
        anchors.fill: parent
        sourceItem: lit
        hideSource: true
        visible: false
    }
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true

        Repeater {
            model: spectrum.curve || spectrum.ring ? 0 : spectrum.count
            Rectangle {
                required property int index
                readonly property real size: spectrum.lengthOf(spectrum.values[index])
                x: spectrum.barX(index)
                y: spectrum.foot - size
                width: spectrum.barWidth(index)
                height: spectrum.mirrored ? size * 2 : size
            }
        }
        Repeater {
            model: spectrum.ring && !spectrum.line ? spectrum.count : 0
            Item {
                required property int index
                x: mask.width / 2
                y: mask.height / 2
                rotation: spectrum.angleOf(index)
                transformOrigin: Item.TopLeft
                Rectangle {
                    // a little wider than the bar, whose own edges are smooth already
                    x: spectrum.innerRadius - 1
                    y: -height / 2
                    readonly property real size: spectrum.lengthOf(spectrum.values[parent.index])
                    // Not `visible`: changing that has no effect inside a mask
                    width: size > 0 ? size + 1 : 0
                    height: spectrum.thickness + 2
                }
            }
        }
        Loader {
            anchors.fill: parent
            active: spectrum.curve
            sourceComponent: Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: spectrum.line ? "white" : "transparent"
                    strokeWidth: Math.max(1.5, spectrum.u * 0.18)
                    fillColor: Qt.rgba(1, 1, 1, spectrum.line ? 0.25 : 1)
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline { path: spectrum.outline() }
                }
            }
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: litTexture
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    // ---- wave: a smooth curve through the bands ----
    function wavePoints(list, up) {
        const n = count;
        const v = i => Math.max(0, Math.min(1, list[Math.max(0, Math.min(n - 1, i))] || 0));
        // Soften single loud bands first, or the wave would be a row of spikes
        const soft = Array.from({ length: n }, (_, i) => (v(i - 1) + 4 * v(i) + v(i + 1)) / 6);
        const at = i => soft[Math.max(0, Math.min(n - 1, i))];
        const step = width / Math.max(1, n - 1);
        const parts = Math.max(1, Math.min(8, Math.round(step / 3)));
        const points = [];
        for (let i = 0; i < n - 1; ++i) {
            const a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2);
            for (let k = 0; k < parts; ++k) {
                const t = k / parts;             // Catmull-Rom spline
                const y = b + t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a))) / 2;
                points.push(Qt.point((i + t) * step, foot - up * Math.max(0, Math.min(1, y)) * reach));
            }
        }
        points.push(Qt.point(width, foot - up * at(n - 1) * reach));
        return points;
    }

    // The closed shape of the wave and of the thin line style
    function outline() {
        if (wave) {
            const top = wavePoints(values, 1);
            const bottom = mirrored ? wavePoints(values, -1).reverse()
                                    : [Qt.point(width, foot), Qt.point(0, foot)];
            return top.concat(bottom, [top[0]]);
        }
        const n = count, points = [];
        const at = i => Math.max(0, Math.min(1, values[i] || 0)) * reach;
        if (ring) {
            for (let i = 0; i <= n; ++i) {
                const a = angleOf(i % n) * Math.PI / 180, r = innerRadius + at(i % n);
                points.push(Qt.point(width / 2 + r * Math.cos(a), height / 2 + r * Math.sin(a)));
            }
            return points;
        }
        const x = i => (i + 0.5) * width / n;
        points.push(Qt.point(0, foot));
        for (let i = 0; i < n; ++i)
            points.push(Qt.point(x(i), foot - at(i)));
        points.push(Qt.point(width, foot));
        if (mirrored) {
            for (let i = n - 1; i >= 0; --i)
                points.push(Qt.point(x(i), foot + at(i)));
        }
        points.push(Qt.point(0, foot));
        return points;
    }

    // ---- peak markers; a second curve for a wave ----
    Loader {
        anchors.fill: parent
        active: spectrum.showPeaks && spectrum.wave
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            visible: spectrum.peaks.some(v => v > 0)
            ShapePath {
                strokeColor: spectrum.host.accent
                strokeWidth: Math.max(1, spectrum.u * 0.12)
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                PathMultiline {
                    paths: (spectrum.mirrored ? [1, -1] : [1]).map(up => spectrum.wavePoints(spectrum.peaks, up))
                }
            }
        }
    }
    readonly property real peakSize: segmented ? Math.max(1, segStart(1) - segGap) : Math.max(1, Math.round(u * 0.15))
    // Where the marker starts, measured from the foot of the bar. -1 = none: it only
    // shows above the bar, or quiet bands would be all marker and no bar.
    function peakAt(i) {
        const size = lengthOf(peaks[i]);
        return size > lengthOf(values[i]) ? (segmented ? size - segStart(1) : Math.min(size, reach - peakSize)) : -1;
    }
    Repeater {
        model: spectrum.showPeaks && !spectrum.ring && !spectrum.wave ? spectrum.count * (spectrum.mirrored ? 2 : 1) : 0
        Rectangle {
            required property int index
            readonly property int band: index % spectrum.count
            readonly property bool below: index >= spectrum.count
            readonly property real at: spectrum.peakAt(band)
            visible: at >= 0
            x: spectrum.barX(band)
            y: below ? spectrum.foot + at : spectrum.foot - at - height
            width: spectrum.barWidth(band)
            height: spectrum.peakSize
            color: spectrum.host.accent
        }
    }
    Repeater {
        model: spectrum.showPeaks && spectrum.ring ? spectrum.count : 0
        Item {
            required property int index
            readonly property real at: spectrum.peakAt(index)
            visible: at >= 0
            x: spectrum.width / 2
            y: spectrum.height / 2
            rotation: spectrum.angleOf(index)
            transformOrigin: Item.TopLeft
            Rectangle {
                x: spectrum.innerRadius + parent.at
                y: -height / 2
                width: spectrum.peakSize
                height: spectrum.thickness
                color: spectrum.host.accent
                antialiasing: true
            }
        }
    }
}
