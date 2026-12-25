import QtQuick

// A button that shows the chosen option and lists the others in a menu. options: [{ value, label }]; title is what it
// chooses, for a screen reader.
PrButton {
    id: root
    property var options: []
    property var current
    property string fallback: ""
    property string title: ""
    signal picked(var value)

    readonly property var chosen: options.find(o => o.value === current) ?? null
    label: chosen ? chosen.label : fallback
    symbol: "arrow_drop_down"
    field: true
    name: title !== "" ? title + ": " + label : label
    role: Accessible.ComboBox
    onClicked: {
        list.model = root.options.map(o => ({
            text: o.label,
            iconName: o.value === root.current ? "check" : "",
            action: () => root.picked(o.value)
        }));
        list.open(root, Qt.point(0, height + 4));
    }
    PrMenu { id: list }
}
