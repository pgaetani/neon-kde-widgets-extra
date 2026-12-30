// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

NeonConfigPage {
    id: page

    settingKeys: ["source", "stereo", "lowFrequency", "highFrequency", "layout", "side", "coloring", "bands", "framerate", "smoothing", "showPeaks", "showScale", "panelWidth"]
    property string cfg_source
    property alias cfg_stereo: stereo.checked
    property alias cfg_lowFrequency: lowFrequency.value
    property alias cfg_highFrequency: highFrequency.value
    property alias cfg_layout: layoutBox.currentIndex
    property alias cfg_side: side.currentIndex
    property alias cfg_coloring: coloring.currentIndex
    property alias cfg_bands: bands.value
    property alias cfg_framerate: framerate.value
    property alias cfg_smoothing: smoothing.value
    property alias cfg_showPeaks: showPeaks.checked
    property alias cfg_showScale: showScale.checked
    property alias cfg_panelWidth: panelWidth.value
    property var cfg_sourceDefault
    property var cfg_stereoDefault
    property var cfg_lowFrequencyDefault
    property var cfg_highFrequencyDefault
    property var cfg_layoutDefault
    property var cfg_sideDefault
    property var cfg_coloringDefault
    property var cfg_bandsDefault
    property var cfg_framerateDefault
    property var cfg_smoothingDefault
    property var cfg_showPeaksDefault
    property var cfg_showScaleDefault
    property var cfg_panelWidthDefault

    // ---- audio devices ----
    property var devices: []             // [{ name, text }]
    readonly property var choices: {
        const list = [{ name: "", text: i18n("Whatever is playing (default output)") }].concat(devices);
        if (!list.some(d => d.name === cfg_source))
            list.push({ name: cfg_source, text: i18n("%1 (not connected)", plain(cfg_source)) });
        return list;
    }
    CommandSource {
        command: "LC_ALL=C.UTF-8 timeout 5 pactl -f json list sources"
        onFinished: stdout => {
            let found = [];
            try { found = JSON.parse(stdout); } catch (e) { return; }
            const next = found.map(s => {
                const output = s.name.endsWith(".monitor");
                const text = page.plain(s.description.replace(/^Monitor of /, ""));
                return { name: s.name, text: output ? i18n("Output: %1", text) : i18n("Input: %1", text) };
            }).sort((a, b) => b.text.localeCompare(a.text));
            if (JSON.stringify(next) !== JSON.stringify(page.devices))
                page.devices = next;
        }
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: sourceBox
            Kirigami.FormData.label: i18n("Listen to:")
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            textRole: "text"
            model: page.choices
            readonly property int savedIndex: page.choices.findIndex(d => d.name === page.cfg_source)
            currentIndex: savedIndex
            onActivated: index => {
                page.cfg_source = page.choices[index].name;
                currentIndex = Qt.binding(() => sourceBox.savedIndex);
            }
        }
        QQC2.CheckBox {
            id: stereo
            Kirigami.FormData.label: i18n("Channels:")
            text: i18n("Left and right separately, bass in the middle")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Frequencies (Hz):")
            QQC2.SpinBox {
                id: lowFrequency
                from: 20
                to: 1000
                stepSize: 10
            }
            QQC2.Label { text: "–" }
            QQC2.SpinBox {
                id: highFrequency
                from: 2000
                to: 20000
                stepSize: 500
            }
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.ComboBox {
            id: layoutBox
            Kirigami.FormData.label: i18n("Shape:")
            model: [i18n("Bars"), i18n("Mirrored bars"), i18n("Ring (plain bars in a panel)"),
                    i18n("Wave"), i18n("Mirrored wave")]
        }
        QQC2.Label {
            text: i18n("Segmented, solid, thin line or gradient: see Appearance")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
        QQC2.ComboBox {
            id: side
            Kirigami.FormData.label: i18n("Starts from:")
            enabled: layoutBox.currentIndex !== 2
            model: [i18n("Bottom"), i18n("Top"), i18n("Left (for tall widgets)"), i18n("Right (for tall widgets)")]
        }
        QQC2.ComboBox {
            id: coloring
            Kirigami.FormData.label: i18n("Colors:")
            model: [i18n("Neon to accent by loudness"), i18n("Neon to accent by frequency"), i18n("Neon color only")]
        }
        QQC2.SpinBox {
            id: bands
            Kirigami.FormData.label: i18n("Bands:")
            from: 8
            to: 128
            stepSize: 2
        }
        QQC2.CheckBox {
            id: showPeaks
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Peak markers")
        }
        QQC2.CheckBox {
            id: showScale
            text: i18n("Frequency scale, if there's room")
        }
        QQC2.SpinBox {
            id: panelWidth
            Kirigami.FormData.label: i18n("Length in a panel (pixels):")
            from: 40
            to: 4000
            stepSize: 20
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.Slider {
            id: smoothing
            Kirigami.FormData.label: i18n("Smoothness:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            from: 0
            to: 100
            stepSize: 1
        }
        QQC2.SpinBox {
            id: framerate
            Kirigami.FormData.label: i18n("Frames per second:")
            from: 10
            to: 144
            stepSize: 5
        }
    }
}
