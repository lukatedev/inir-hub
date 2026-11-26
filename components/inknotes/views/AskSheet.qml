import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"

// One question over the window: a text to enter, or a plain confirmation.
InkSheet {
    id: root
    property string message: ""
    property bool field: false
    property string value: ""
    property string action: ""
    property bool danger: false
    // A second answer beside the main one (empty: none).
    property string alt: ""
    readonly property bool typing: input.focused
    signal accepted(string value)
    signal altChosen()

    onOpenChanged: if (root.open && root.field) { input.text = root.value; focusLater.restart() }
    Timer { id: focusLater; interval: 0; onTriggered: { input.focusField(); input.selectAll() } }

    InkText { visible: root.message !== ""; Layout.fillWidth: true; text: root.message; wrapMode: Text.Wrap; color: InkSkin.muted }
    InkField { id: input; visible: root.field; Layout.fillWidth: true; onAccepted: root.accepted(input.text) }
    RowLayout {
        Layout.fillWidth: true
        Item { Layout.fillWidth: true }
        InkButton { label: Translation.tr("Cancel"); onClicked: root.closed() }
        InkButton { visible: root.alt !== ""; label: root.alt; onClicked: root.altChosen() }
        InkButton { label: root.action; primary: !root.danger; danger: root.danger; onClicked: root.accepted(input.text) }
    }
}
