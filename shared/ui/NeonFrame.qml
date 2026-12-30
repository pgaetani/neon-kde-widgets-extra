// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

// The HUD box around a widget: background, border, scan band, glow and scanlines.
// Children are placed inside it. Use it directly for a view that isn't a list of metrics.
Item {
    id: hud

    required property var host           // the NeonCore (colors and effects)
    property real u: 10                  // scale unit
    property real contentMargin: u * 0.5
    default property alias content: contentLayer.data

    // Holo: dark backdrop that fades to transparent at the edges
    Item {
        id: fadeSource
        anchors.fill: frame
        visible: false
        Rectangle {
            anchors.fill: parent
            anchors.margins: hud.u * 1.2
            radius: hud.u
            color: Qt.rgba(0.02, 0.02, 0.07, hud.host.backgroundAlpha)
        }
    }
    MultiEffect {
        anchors.fill: fadeSource
        source: fadeSource
        visible: hud.host.holo && hud.host.backgroundAlpha > 0
        autoPaddingEnabled: true
        blurEnabled: true
        blurMax: 64
        blur: 1.0
    }

    Item {
        id: frame
        anchors.fill: parent
        anchors.margins: Math.round(hud.u * 0.4)
        readonly property real c: hud.u * 1.6
    }

    Shape {
        anchors.fill: frame
        visible: !hud.host.holo
        layer.enabled: true
        layer.samples: 4

        ShapePath {
            // no outline when the border is off; the background shape stays
            strokeColor: hud.host.borderEnabled ? hud.host.withAlpha(hud.host.primary, 0.6) : "transparent"
            strokeWidth: Math.max(1, hud.u * 0.08)
            fillColor: Qt.rgba(0.02, 0.02, 0.07, hud.host.backgroundAlpha)
            joinStyle: ShapePath.MiterJoin
            startX: frame.c; startY: 0
            PathLine { x: frame.width;           y: 0 }
            PathLine { x: frame.width;           y: frame.height - frame.c }
            PathLine { x: frame.width - frame.c; y: frame.height }
            PathLine { x: 0;                     y: frame.height }
            PathLine { x: 0;                     y: frame.c }
            PathLine { x: frame.c;               y: 0 }
        }
    }

    Shape {
        id: brackets
        anchors.fill: frame
        visible: hud.host.holo && hud.host.borderEnabled
        layer.enabled: true
        layer.samples: 4
        readonly property real w: frame.width
        readonly property real h: frame.height
        readonly property real c: frame.c
        readonly property real arm: hud.u * 1.8

        ShapePath {
            strokeColor: hud.host.withAlpha(hud.host.primary, 0.8)
            strokeWidth: Math.max(1, hud.u * 0.12)
            fillColor: "transparent"
            joinStyle: ShapePath.MiterJoin
            capStyle: ShapePath.FlatCap

            startX: 0; startY: brackets.c + brackets.arm
            PathLine { x: 0;                           y: brackets.c }
            PathLine { x: brackets.c;                  y: 0 }
            PathLine { x: brackets.c + brackets.arm;   y: 0 }
            PathMove { x: brackets.w - brackets.arm;   y: 0 }
            PathLine { x: brackets.w;                  y: 0 }
            PathLine { x: brackets.w;                  y: brackets.arm }
            PathMove { x: brackets.w;                  y: brackets.h - brackets.c - brackets.arm }
            PathLine { x: brackets.w;                  y: brackets.h - brackets.c }
            PathLine { x: brackets.w - brackets.c;     y: brackets.h }
            PathLine { x: brackets.w - brackets.c - brackets.arm; y: brackets.h }
            PathMove { x: brackets.arm;                y: brackets.h }
            PathLine { x: 0;                           y: brackets.h }
            PathLine { x: 0;                           y: brackets.h - brackets.arm }
        }
    }

    Rectangle {
        visible: hud.host.borderEnabled
        x: frame.x + frame.width - width - hud.u * 2
        y: frame.y - height / 2
        width: hud.u * 5
        height: hud.u * 0.3
        color: hud.host.accent
    }
    Rectangle {
        visible: hud.host.borderEnabled
        x: frame.x + hud.u * 2
        y: frame.y + frame.height - height / 2
        width: hud.u * 3
        height: hud.u * 0.3
        color: hud.host.primary
    }

    // Slow sweeping scan band. Moved by a ~15 fps timer instead of an animation:
    // it's slow enough to look the same, and costs a quarter of the redraws.
    readonly property int sweepTime: 6000
    readonly property int sweepStart: Math.random() * sweepTime     // not all widgets in step
    Beat {
        running: sweepArea.visible && hud.host.fullShown
        onTriggered: {
            const part = (Date.now() + hud.sweepStart) % hud.sweepTime / hud.sweepTime;
            sweepBand.y = part * (sweepArea.height + sweepBand.height) - sweepBand.height;
        }
    }
    Item {
        id: sweepArea
        anchors.fill: frame
        anchors.margins: frame.c * 0.5
        clip: true
        visible: hud.host.sweepEnabled

        Rectangle {
            id: sweepBand
            width: parent.width
            height: parent.height * 0.3
            y: -height
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: hud.host.withAlpha(hud.host.primary, 0.07) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    // Neon glow and Holo shadow, drawn under the content
    NeonGlow {
        anchors.fill: contentLayer
        source: contentLayer
        glowEnabled: hud.host.glowEnabled
        strength: hud.host.glowStrength
        holo: hud.host.holo
        unit: hud.u
    }

    Item {
        id: contentLayer
        anchors.fill: frame
        anchors.margins: Math.round(hud.contentMargin)
    }

    Canvas {
        anchors.fill: frame
        anchors.margins: frame.c * 0.5
        visible: hud.host.scanlinesEnabled
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = "rgba(0, 0, 0, 0.18)";
            for (let y = 0; y < height; y += 3)
                ctx.fillRect(0, y, width, 1);
        }
    }
}
