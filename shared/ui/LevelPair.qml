// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Taken from neon-kde-widgets by sndpkiran.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// "Warning [  ] %   Critical [  ] %". Warning always stays below critical.
// Ranges are fixed (not bound to each other) so loading saved values in any
// order can't clamp them; the ordering is enforced when the user edits.
RowLayout {
    id: pair
    property alias warn: warnBox.value
    property alias crit: critBox.value
    property int minimum: 1
    property int maximum: 100
    property string unit: "%"
    spacing: Kirigami.Units.smallSpacing

    QQC2.Label { text: i18n("Warning") }
    QQC2.SpinBox {
        id: warnBox
        from: pair.minimum
        to: pair.maximum - 1
        onValueModified: if (value >= critBox.value) critBox.value = value + 1
    }
    QQC2.Label { text: pair.unit }
    Item { Layout.preferredWidth: Kirigami.Units.largeSpacing }
    QQC2.Label { text: i18n("Critical") }
    QQC2.SpinBox {
        id: critBox
        from: pair.minimum + 1
        to: pair.maximum
        onValueModified: if (value <= warnBox.value) warnBox.value = value - 1
    }
    QQC2.Label { text: pair.unit }
}
