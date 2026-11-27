import QtQuick

// An on/off switch: a track with a knob that slides to the accent side when on.
Rectangle {
    id: root
    property bool checked: false
    property string label: ""
    signal toggled(bool checked)

    implicitWidth: Math.round(PrSkin.body * 2.8)
    implicitHeight: Math.round(PrSkin.body * 1.6)
    radius: height / 2
    color: root.checked ? PrSkin.accent : PrSkin.plate
    border.width: root.checked ? 0 : 1
    border.color: PrSkin.edge
    opacity: root.enabled ? 1 : 0.4
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.label
    Accessible.checked: root.checked

    Rectangle {
        width: parent.height - PrSkin.small * 1.5
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - PrSkin.small * 0.75 : PrSkin.small * 0.75
        color: root.checked ? PrSkin.onAccent : PrSkin.muted
        Behavior on x { NumberAnimation { duration: 120 } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
