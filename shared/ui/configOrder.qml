// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "metrics.js" as Metrics
import "order.js" as Order

// Shared by all widgets: lists whatever the widget's metrics.js declares.
KCM.SimpleKCM {
    id: page

    property string cfg_metricOrder
    property string cfg_metricOrderDefault

    readonly property var defaultOrder: Metrics.list.map(m => m.key)
    property bool saving: false

    function load() {
        orderModel.clear();
        for (const k of Order.merge(cfg_metricOrder, defaultOrder))
            orderModel.append({ key: k });
    }
    function save() {
        const o = [];
        for (let i = 0; i < orderModel.count; i++)
            o.push(orderModel.get(i).key);
        saving = true;
        cfg_metricOrder = o.join(",");
        saving = false;
    }
    onCfg_metricOrderChanged: if (!saving) load()
    Component.onCompleted: load()

    ListModel { id: orderModel }

    footer: QQC2.Control {
        padding: Kirigami.Units.largeSpacing
        contentItem: RowLayout {
            Item { Layout.fillWidth: true }
            QQC2.Button {
                text: i18n("Reset to Defaults")
                icon.name: "edit-reset"
                enabled: page.cfg_metricOrder !== "" && page.cfg_metricOrder !== page.defaultOrder.join(",")
                onClicked: page.cfg_metricOrder = page.cfg_metricOrderDefault
            }
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        QQC2.Label {
            Layout.fillWidth: true
            Layout.bottomMargin: Kirigami.Units.largeSpacing
            text: i18n("Drag items to change their order on the widget and in the panel. Items turned off on the Metrics page keep their place.")
            wrapMode: Text.WordWrap
        }

        ListView {
            id: list
            Layout.fillWidth: true
            implicitHeight: contentHeight
            interactive: false
            model: orderModel
            moveDisplaced: Transition {
                YAnimator { duration: Kirigami.Units.longDuration; easing.type: Easing.InOutQuad }
            }

            delegate: Item {
                id: delegateRoot
                required property int index    // read by the drag handle
                required property string key
                width: ListView.view.width
                implicitHeight: entry.implicitHeight

                QQC2.ItemDelegate {
                    id: entry
                    width: delegateRoot.width
                    hoverEnabled: false
                    down: false
                    contentItem: RowLayout {
                        Kirigami.ListItemDragHandle {
                            listItem: entry
                            listView: list
                            onMoveRequested: (oldIndex, newIndex) => orderModel.move(oldIndex, newIndex, 1)
                            onDropped: page.save()
                        }
                        QQC2.Label {
                            Layout.fillWidth: true
                            text: i18n(Metrics.list.find(m => m.key === delegateRoot.key).name)
                        }
                    }
                }
            }
        }
    }
}
