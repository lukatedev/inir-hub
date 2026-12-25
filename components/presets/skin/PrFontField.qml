import QtQuick
import QtQuick.Layouts

// A font family typed in a field, with the installed families that match it to pick from while typing. text is what
// the field shows; edited(text) for every change.
ColumnLayout {
    id: root
    property string text: ""
    property string label: ""
    signal edited(string text)
    spacing: PrSkin.small / 2
    property var families: []
    readonly property var matches: {
        const q = field.text.trim().toLowerCase();
        if (!field.focused || q === "") return [];
        return root.families.filter(f => f.toLowerCase().indexOf(q) >= 0 && f !== field.text).slice(0, 6);
    }

    onTextChanged: if (field.text !== root.text) field.text = root.text
    Component.onCompleted: field.text = root.text

    PrField {
        id: field
        label: root.label
        Layout.preferredWidth: PrSkin.body * 14
        placeholder: "Sans"
        onFocusedChanged: if (field.focused && root.families.length === 0) root.families = Qt.fontFamilies()
        onTextChanged: if (field.text !== root.text) root.edited(field.text)
    }
    Flow {
        visible: root.matches.length > 0
        Layout.preferredWidth: PrSkin.body * 14
        spacing: 2
        Repeater {
            model: root.matches
            PrButton {
                required property string modelData
                label: modelData
                quiet: true
                onClicked: field.text = modelData
            }
        }
    }
}
