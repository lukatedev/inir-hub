import QtQuick

// A few options side by side; the chosen one is filled. options: [{ value, label }].
Row {
    id: root
    property var options: []
    property var current
    signal picked(var value)
    spacing: 2
    Repeater {
        model: root.options
        PrButton {
            required property var modelData
            label: modelData.label
            toggled: modelData.value === root.current
            onClicked: root.picked(modelData.value)
        }
    }
}
