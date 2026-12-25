pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property alias text: input.text
    property alias placeholderText: placeholder.text
    property alias echoMode: input.echoMode
    property string glyph: ""
    property bool clearable: true
    signal accepted()
    signal edited(string value)

    function focusField(): void { input.forceActiveFocus() }

    implicitHeight: StudioSkin.controlH
    implicitWidth: Math.round(StudioSkin.unit * 18)
    radius: StudioSkin.radiusSm
    color: StudioSkin.field
    border.width: 1
    border.color: input.activeFocus ? StudioSkin.brand : StudioSkin.edge

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: StudioSkin.gapSm
        anchors.rightMargin: StudioSkin.gapSm
        spacing: StudioSkin.gapXs

        StIcon {
            visible: root.glyph.length > 0
            glyph: root.glyph
            size: Math.round(StudioSkin.fontBody * 1.25)
            color: input.activeFocus ? StudioSkin.text : StudioSkin.muted
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            StText {
                id: placeholder
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                visible: input.text.length === 0
                color: StudioSkin.subtle
                elide: Text.ElideRight
            }

            TextInput {
                id: input
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                color: StudioSkin.text
                selectionColor: StudioSkin.brand
                selectedTextColor: StudioSkin.onBrand
                font.family: StudioSkin.fontMain
                font.pixelSize: StudioSkin.fontBody
                selectByMouse: true
                onAccepted: root.accepted()
                onTextEdited: root.edited(text)
            }
        }

        StIcon {
            visible: root.clearable && input.text.length > 0
            glyph: "close"
            size: Math.round(StudioSkin.fontBody * 1.15)
            color: StudioSkin.muted
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: { input.text = ""; root.edited("") }
            }
        }
    }
}
