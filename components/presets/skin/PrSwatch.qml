import QtQuick
import QtQuick.Layouts

// A colour: a swatch of it and its hex code to type. text is what the field shows; edited(text) for every change.
RowLayout {
    id: root
    property string text: ""
    property bool valid: true
    property string placeholder: ""
    property string label: ""
    signal edited(string text)
    spacing: PrSkin.small

    onTextChanged: if (field.text !== root.text) field.text = root.text
    Component.onCompleted: field.text = root.text

    Rectangle {
        implicitWidth: PrSkin.control
        implicitHeight: PrSkin.control
        radius: PrSkin.radius
        // The colour shown is the setting itself, read from the preset.
        color: root.valid && root.text !== "" ? root.text : "transparent"
        border.width: 1
        border.color: PrSkin.line
        PrGlyph { anchors.centerIn: parent; visible: root.text === "" || !root.valid; name: root.valid ? "format_color_reset" : "error"; color: root.valid ? PrSkin.muted : PrSkin.danger }
    }
    PrField {
        id: field
        label: root.label
        invalid: !root.valid
        Layout.preferredWidth: PrSkin.body * 7
        placeholder: root.placeholder
        onTextChanged: if (field.text !== root.text) root.edited(field.text)
    }
}
