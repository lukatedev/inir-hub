import QtQuick
import QtQuick.Layouts
import "../skin"

// One row of a pane that opens something. note: a word or a number at its end; options adds a button for its menu,
// which a right click opens too.
PrPressable {
    id: root
    property string label: ""
    property string symbol: ""
    property string note: ""
    property bool selected: false
    property string options: ""
    signal menu(Item anchor)
    name: root.note !== "" ? root.label + ", " + root.note : root.label
    Accessible.selectable: true
    Accessible.selected: root.selected
    implicitHeight: Math.round(PrSkin.body * 2.8)
    radius: PrSkin.radius
    color: root.selected ? PrSkin.rowOn : root.hovered ? PrSkin.hover : "transparent"
    readonly property color ink: root.selected ? PrSkin.rowOnInk : PrSkin.text

    TapHandler { enabled: root.options !== ""; acceptedButtons: Qt.RightButton; onTapped: root.menu(root) }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: PrSkin.gap
        anchors.rightMargin: more.visible ? 0 : PrSkin.gap
        spacing: PrSkin.gap
        PrGlyph { name: root.symbol; color: root.ink; fill: root.selected ? 1 : 0 }
        PrText { Layout.fillWidth: true; text: root.label; color: root.ink; Accessible.ignored: true }
        PrText { visible: root.note !== ""; text: root.note; role: "meta"; color: root.selected ? PrSkin.rowOnInk : PrSkin.muted; Accessible.ignored: true }
        PrButton { id: more; visible: root.options !== ""; symbol: "more_vert"; quiet: true; hint: root.options; onClicked: root.menu(more) }
    }
}
