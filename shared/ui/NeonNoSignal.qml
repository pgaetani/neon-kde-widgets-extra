import QtQuick
import QtQuick.Layouts

// Blinking "NO SIGNAL" with the reason below it, sized to the space it gets.
Item {
    id: message

    required property var host           // the NeonCore
    property string reason: host.offlineText
    property real maxU: 20
    readonly property real u: Math.max(3, Math.min(maxU, width / 12, height / 3.8))

    Layout.fillWidth: true
    Layout.fillHeight: true

    Column {
        anchors.centerIn: parent
        spacing: message.u * 0.2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "NO SIGNAL"
            font.family: message.host.fontFamily
            font.bold: true
            font.letterSpacing: message.u * 0.15
            font.pixelSize: message.u * 1.8
            color: message.host.accent
            opacity: message.host.blink ? 1 : 0.7
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "// " + message.reason
            font.family: message.host.fontFamily
            font.pixelSize: message.u * 0.75
            color: message.host.withAlpha(message.host.primary, 0.8)
        }
    }
}
