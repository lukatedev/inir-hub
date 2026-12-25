import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"

// One question over the window: a text to enter, or a plain confirmation.
PrSheet {
    id: root
    property string message: ""
    property bool field: false
    property string value: ""
    property string action: ""
    property bool danger: false
    // What the text is, above its box.
    property string label: ""
    signal accepted(string value)

    firstField: root.field ? input : null
    onOpenChanged: if (root.open && root.field) input.text = root.value

    PrText { visible: root.message !== ""; Layout.fillWidth: true; text: root.message; wrapMode: Text.Wrap; elide: Text.ElideNone; color: PrSkin.muted }
    PrText { visible: root.field; Layout.fillWidth: true; text: root.label; role: "label" }
    PrField { id: input; visible: root.field; label: root.label; Layout.fillWidth: true; onAccepted: if (input.text.trim() !== "") root.accepted(input.text) }
    footer: [
        Item { Layout.fillWidth: true },
        PrButton { label: Translation.tr("Cancel"); onClicked: root.closed() },
        PrButton { label: root.action; primary: !root.danger; danger: root.danger; enabled: !root.field || input.text.trim() !== ""; onClicked: root.accepted(input.text) }
    ]
}
