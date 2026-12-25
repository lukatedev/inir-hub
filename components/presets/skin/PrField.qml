import QtQuick
import QtQuick.Controls

// A one-line text box on a tonal plate; the accent ring shows it has the keyboard. label is what a screen reader calls
// it: the same words as the PrText above it, where there is one.
Rectangle {
    id: root
    property alias text: edit.text
    property string label: ""
    property string placeholder: ""
    property string icon: ""
    property bool invalid: false
    signal accepted()
    // Down pressed in the field: on to the list it filters.
    signal leaveDown()
    readonly property bool focused: edit.activeFocus
    function focusField(): void { edit.forceActiveFocus(Qt.TabFocusReason) }
    function selectAll(): void { edit.selectAll() }

    implicitHeight: PrSkin.control
    implicitWidth: PrSkin.body * 12
    radius: PrSkin.radius
    color: PrSkin.plate
    border.width: focused ? 2 : 1
    border.color: invalid ? PrSkin.danger : focused ? PrSkin.mark : PrSkin.line
    opacity: enabled ? 1 : 0.4

    PrGlyph {
        id: lead
        visible: root.icon !== ""
        x: PrSkin.gap
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        color: PrSkin.muted
    }
    TextField {
        id: edit
        anchors.fill: parent
        anchors.leftMargin: lead.visible ? lead.x + lead.width + PrSkin.small - leftPadding : 0
        leftPadding: PrSkin.gap
        rightPadding: PrSkin.gap
        background: null
        color: PrSkin.text
        placeholderText: root.placeholder
        placeholderTextColor: PrSkin.muted
        selectionColor: PrSkin.accent
        selectedTextColor: PrSkin.inkOnAccent
        font.pixelSize: PrSkin.body
        verticalAlignment: TextInput.AlignVCenter
        onAccepted: root.accepted()
        Keys.onDownPressed: root.leaveDown()
        Accessible.name: root.label || root.placeholder
    }
}
