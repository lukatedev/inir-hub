import QtQuick

// A few options side by side; the chosen one is filled. options: [{ value, label }].
Row {
    id: root
    property var options: []
    property var current
    property string label: ""
    signal picked(var value)
    spacing: 2
    Repeater {
        model: root.options
        PrButton {
            required property var modelData
            label: modelData.label
            name: root.label !== "" ? root.label + ": " + modelData.label : modelData.label
            toggled: modelData.value === root.current
            onClicked: root.picked(modelData.value)
        }
    }
}
