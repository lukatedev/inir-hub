import QtQuick

// The outline round the control that has the keyboard, just outside it.
Rectangle {
    property bool shown: false
    property real around: 0
    visible: shown
    anchors.fill: parent
    anchors.margins: -3
    radius: around + 3
    color: "transparent"
    border.width: 2
    border.color: PrSkin.mark
}
