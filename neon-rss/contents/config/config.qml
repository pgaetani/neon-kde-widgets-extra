import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Feeds")
        icon: "news-subscribe"
        source: "configFeeds.qml"
    }
    ConfigCategory {
        name: i18n("Ticker")
        icon: "preferences-desktop-text"
        source: "configTicker.qml"
    }
    ConfigCategory {
        name: i18n("Appearance")
        icon: "preferences-desktop-color"
        source: "configAppearance.qml"
    }
}
