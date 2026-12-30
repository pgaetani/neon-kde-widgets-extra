// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: VisualizerPanel { host: neon; look: settings; source: audio }
    fullRepresentation: VisualizerView { host: neon; look: settings; source: audio }
    toolTipMainText: Plasmoid.title
    toolTipSubText: neon.offlineText ? neon.noSignal : neon.statusText
    toolTipTextFormat: Text.PlainText

    // What the views need besides the appearance settings in NeonCore
    QtObject {
        id: settings
        readonly property int layout: root.cfg.layout            // see Spectrum
        readonly property int side: root.cfg.side                // see Turned
        readonly property int coloring: root.cfg.coloring        // 0 = level, 1 = frequency, 2 = one color
        readonly property bool showPeaks: root.cfg.showPeaks
        readonly property bool showScale: root.cfg.showScale
        readonly property int panelWidth: root.cfg.panelWidth
    }

    NeonCore {
        id: neon
        widget: root
        title: "SND.VSLZR"
        offlineText: say(audio.problem)
        statusText: offlineText ? i18n("OFFLINE") : audio.silent ? i18nc("no sound", "IDLE") : i18n("LIVE") + " // " + audio.bands + " BND"
    }

    AudioSource {
        id: audio
        device: root.cfg.source
        stereo: root.cfg.stereo
        bands: Math.round(root.cfg.bands / 2) * 2                // cava needs an even number for stereo
        framerate: root.cfg.framerate
        smoothing: root.cfg.smoothing
        lowFrequency: root.cfg.lowFrequency
        highFrequency: root.cfg.highFrequency
    }
}
