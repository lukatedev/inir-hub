import QtQuick
import "../ui"
import "../state"

// One option: its name, what it does, and the few values it takes.
Item {
    id: root

    property string label: ""
    property string detail: ""
    property string key: ""
    property var options: []        // [value, name] pairs

    width: parent?.width ?? 0
    height: Math.max(words.height, picks.height) + Skin.px(26)

    Column {
        id: words
        width: parent.width * 0.42
        anchors.verticalCenter: parent.verticalCenter
        spacing: Skin.px(3)
        Txt { width: parent.width; role: "label"; size: 15; text: root.label; wrapMode: Text.Wrap }
        Txt { width: parent.width; visible: root.detail.length > 0; role: "small"; text: root.detail; color: Skin.aisle; wrapMode: Text.Wrap }
    }
    Flow {
        id: picks
        anchors { left: words.right; leftMargin: Skin.px(24); right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: Skin.px(6)
        Repeater {
            model: root.options
            Choice {
                required property var modelData
                label: modelData[1]
                on: Corner.options[root.key] === modelData[0]
                onActivated: Corner.set(root.key, modelData[0])
            }
        }
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Skin.rule }
}
