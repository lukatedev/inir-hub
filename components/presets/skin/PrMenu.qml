pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Self-themed cursor-anchored pop-up menu matching Ink Notes' visual language.
// model: [{ text, iconName?, shortcut?, action, danger?, divider? }].
Item {
    id: root
    property var model: []

    function open(anchor: Item, at: point): void {
        const ov = Overlay.overlay;
        if (!ov || !anchor) return;
        const pt = anchor.mapToItem(ov, at.x, at.y);
        const w = menuPopup.implicitWidth;
        const h = menuPopup.implicitHeight;
        menuPopup.x = Math.max(8, Math.min(ov.width - w - 8, pt.x));
        menuPopup.y = Math.max(8, Math.min(ov.height - h - 8, pt.y));
        menuPopup.open();
    }

    Popup {
        id: menuPopup
        parent: Overlay.overlay
        padding: PrSkin.small
        modal: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        implicitWidth: Math.round(PrSkin.body * 16.5)
        implicitHeight: Math.min(Overlay.overlay ? Overlay.overlay.height - 16 : 420, entryCol.implicitHeight + padding * 2)

        background: Rectangle {
            radius: PrSkin.radius
            color: PrSkin.sheet
            border.width: 1
            border.color: PrSkin.edge
        }

        contentItem: Flickable {
            contentWidth: width
            contentHeight: entryCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: entryCol
                width: parent.width
                spacing: 2

                Repeater {
                    model: root.model
                    delegate: Item {
                        id: entryItem
                        required property var modelData
                        readonly property bool isSep: !!modelData.divider
                        width: entryCol.width
                        height: isSep ? 9 : Math.round(PrSkin.body * 1.95)

                        Rectangle {
                            visible: entryItem.isSep
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: PrSkin.small
                            anchors.rightMargin: PrSkin.small
                            height: 1
                            color: PrSkin.edge
                        }

                        Rectangle {
                            visible: !entryItem.isSep
                            anchors.fill: parent
                            radius: PrSkin.smallRadius
                            color: entryArea.containsMouse ? PrSkin.hover : "transparent"
                            scale: entryArea.pressed ? 0.98 : 1.0
                            Behavior on scale { NumberAnimation { duration: PrSkin.feedbackMs; easing.type: Easing.OutCubic } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: PrSkin.gap
                                anchors.rightMargin: PrSkin.gap
                                spacing: PrSkin.small

                                PrGlyph {
                                    visible: (entryItem.modelData.iconName || "") !== ""
                                    name: entryItem.modelData.iconName || ""
                                    color: entryItem.modelData.danger ? PrSkin.danger : PrSkin.muted
                                }

                                PrText {
                                    Layout.fillWidth: true
                                    text: entryItem.modelData.text || ""
                                    color: entryItem.modelData.danger ? PrSkin.danger : PrSkin.text
                                }

                                PrText {
                                    visible: (entryItem.modelData.shortcut || "") !== ""
                                    text: entryItem.modelData.shortcut || ""
                                    role: "meta"
                                    color: PrSkin.muted
                                }
                            }

                            MouseArea {
                                id: entryArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const fn = entryItem.modelData.action;
                                    menuPopup.close();
                                    if (fn) fn();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
