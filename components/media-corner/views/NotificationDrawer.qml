pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Notification Center slide-over drawer: airing episode alerts, followed titles, and custom release reminders.
Item {
    id: root
    property bool open: MediaOptions.notificationsOpen
    anchors.fill: parent
    visible: root.open || slideX < root.width - 2
    z: 55

    readonly property int drawerW: Math.min(Math.round(StudioSkin.unit * 29), Math.round(root.width * 0.88))
    property real slideX: root.open ? (root.width - root.drawerW) : root.width
    property string reminderTitle: ""
    property string reminderNote: ""
    Behavior on slideX { NumberAnimation { duration: StudioSkin.animMedium; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        color: StudioSkin.scrimSoft
        opacity: root.open ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: StudioSkin.animMedium } }
        MouseArea { anchors.fill: parent; onClicked: MediaOptions.notificationsOpen = false }
    }

    Rectangle {
        x: root.slideX
        y: 0
        width: root.drawerW
        height: root.height
        color: StudioSkin.surface
        border.width: 1
        border.color: StudioSkin.glassBorder

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: StudioSkin.gapMd
            spacing: StudioSkin.gapMd

            RowLayout {
                Layout.fillWidth: true
                StText { text: Translation.tr("Notifications"); role: "heading"; Layout.fillWidth: true }
                StButton {
                    glyph: "refresh"
                    variant: "ghost"
                    compact: true
                    enabled: !NotificationStore.checking
                    onClicked: NotificationStore.checkUpdates()
                }
                StButton {
                    visible: NotificationStore.unreadCount > 0
                    label: Translation.tr("Read all")
                    variant: "ghost"
                    compact: true
                    onClicked: NotificationStore.markAllRead()
                }
                StButton { glyph: "close"; variant: "ghost"; compact: true; onClicked: MediaOptions.notificationsOpen = false }
            }

            // Quick custom release reminder
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: remCol.implicitHeight + StudioSkin.gapSm * 2
                radius: StudioSkin.radiusSm
                color: StudioSkin.card
                border.width: 1
                border.color: StudioSkin.edge

                ColumnLayout {
                    id: remCol
                    anchors.fill: parent
                    anchors.margins: StudioSkin.gapSm
                    spacing: StudioSkin.gapXs
                    StText { text: Translation.tr("Add Reminder"); role: "micro"; color: StudioSkin.muted; font.weight: Font.DemiBold }
                    StField { Layout.fillWidth: true; text: root.reminderTitle; placeholderText: Translation.tr("Show, anime or movie…"); onEdited: v => root.reminderTitle = v }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: StudioSkin.gapXs
                        StField { Layout.fillWidth: true; text: root.reminderNote; placeholderText: Translation.tr("Episode or date note"); onEdited: v => root.reminderNote = v; onAccepted: { NotificationStore.addManualReminder(root.reminderTitle, root.reminderNote); root.reminderTitle = ""; root.reminderNote = "" } }
                        StButton {
                            glyph: "add_alert"
                            variant: "brand"
                            compact: true
                            enabled: root.reminderTitle.trim().length > 0
                            onClicked: {
                                NotificationStore.addManualReminder(root.reminderTitle, root.reminderNote)
                                root.reminderTitle = ""
                                root.reminderNote = ""
                            }
                        }
                    }
                }
            }

            // Alerts feed
            StText { text: Translation.tr("Updates"); role: "meta"; color: StudioSkin.muted; font.weight: Font.DemiBold }

            Item {
                visible: NotificationStore.alerts.length === 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(StudioSkin.unit * 7)
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: StudioSkin.gapXs
                    StIcon { Layout.alignment: Qt.AlignHCenter; glyph: "notifications_none"; size: Math.round(StudioSkin.unit * 2.2); color: StudioSkin.subtle }
                    StText { Layout.alignment: Qt.AlignHCenter; text: Translation.tr("No notifications yet"); role: "meta"; color: StudioSkin.muted }
                }
            }

            ListView {
                visible: NotificationStore.alerts.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: StudioSkin.gapXs
                model: NotificationStore.alerts
                ScrollBar.vertical: StScrollBar {}

                delegate: Rectangle {
                    id: alertCard
                    required property var modelData
                    width: ListView.view.width
                    height: aRow.implicitHeight + StudioSkin.gapSm * 2
                    radius: StudioSkin.radiusSm
                    color: alertCard.modelData.read ? StudioSkin.card : StudioSkin.cardHover
                    border.width: 1
                    border.color: alertCard.modelData.read ? StudioSkin.edge : StudioSkin.brand

                    RowLayout {
                        id: aRow
                        anchors.fill: parent
                        anchors.margins: StudioSkin.gapSm
                        spacing: StudioSkin.gapSm
                        StIcon {
                            glyph: alertCard.modelData.kind === "anime" ? "animation" : alertCard.modelData.kind === "reminder" ? "alarm" : "movie"
                            color: StudioSkin.brand
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            StText { Layout.fillWidth: true; text: String(alertCard.modelData.title || ""); font.weight: Font.DemiBold; elide: Text.ElideRight }
                            StText { Layout.fillWidth: true; text: String(alertCard.modelData.message || ""); role: "micro"; color: StudioSkin.muted; wrapMode: Text.WordWrap }
                        }
                        StButton { glyph: "close"; variant: "ghost"; compact: true; onClicked: NotificationStore.removeAlert(alertCard.modelData.id) }
                    }

                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        cursorShape: alertCard.modelData.item ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (alertCard.modelData.item) {
                                MediaOptions.notificationsOpen = false
                                MediaOptions.openDetail(alertCard.modelData.item)
                            }
                        }
                    }
                }
            }

            // Tracked releases chips
            ColumnLayout {
                visible: NotificationStore.tracked.length > 0
                Layout.fillWidth: true
                spacing: StudioSkin.gapXs
                StText { text: Translation.tr("Following (%1)").arg(NotificationStore.tracked.length); role: "meta"; color: StudioSkin.muted; font.weight: Font.DemiBold }
                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    Repeater {
                        model: NotificationStore.tracked.slice(0, 12)
                        StPill {
                            required property var modelData
                            label: modelData.title
                            glyph: "notifications_active"
                            selected: false
                            onClicked: NotificationStore.toggleTrack(modelData)
                        }
                    }
                }
            }
        }
    }
}
