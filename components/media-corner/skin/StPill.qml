pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string label: ""
    property string glyph: ""
    property bool selected: false
    signal clicked()

    implicitHeight: Math.round(StudioSkin.controlH * 0.82)
    implicitWidth: row.implicitWidth + StudioSkin.gapMd * 1.5
    radius: StudioSkin.radiusPill
    color: root.selected ? StudioSkin.accent : (mouse.containsMouse ? StudioSkin.cardHover : StudioSkin.card)
    border.width: root.selected ? 0 : 1
    border.color: StudioSkin.edge

    Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: StudioSkin.gapXs
        StIcon {
            visible: root.glyph.length > 0
            glyph: root.glyph
            size: Math.round(StudioSkin.fontMeta * 1.25)
            color: root.selected ? StudioSkin.onAccent : StudioSkin.muted
        }
        StText {
            text: root.label
            role: "meta"
            font.weight: root.selected ? Font.DemiBold : Font.Medium
            color: root.selected ? StudioSkin.onAccent : StudioSkin.text
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
