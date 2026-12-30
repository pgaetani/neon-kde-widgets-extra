import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

// Settings page with a "Reset to Defaults" button.
// List the page's settings in settingKeys and declare a `cfg_<name>Default`
// property for each: Plasma passes every setting's default value that way.
KCM.SimpleKCM {
    id: base

    property var settingKeys: []

    readonly property bool allDefault: settingKeys.every(k =>
        base["cfg_" + k + "Default"] === undefined
        || String(base["cfg_" + k]) === String(base["cfg_" + k + "Default"]))

    function resetToDefaults() {
        for (const k of settingKeys) {
            const d = base["cfg_" + k + "Default"];
            if (d !== undefined)
                base["cfg_" + k] = d;
        }
    }

    footer: QQC2.Control {
        padding: Kirigami.Units.largeSpacing
        contentItem: RowLayout {
            Item { Layout.fillWidth: true }
            QQC2.Button {
                text: i18n("Reset to Defaults")
                icon.name: "edit-reset"
                enabled: !base.allDefault
                onClicked: base.resetToDefaults()
            }
        }
    }
}
