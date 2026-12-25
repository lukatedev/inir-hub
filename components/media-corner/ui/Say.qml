import QtQuick

// What an empty, loading or failed part says, and the one thing to do about it.
Column {
    id: root

    property string title: ""
    property string detail: ""
    property string action: ""
    property bool busy: false
    signal chosen()

    spacing: Skin.px(10)

    Txt { width: parent.width; role: "heading"; text: root.title; wrapMode: Text.Wrap }
    Txt { width: Math.min(parent.width, Skin.px(560)); visible: root.detail.length > 0; text: root.detail; color: Skin.aisle; wrapMode: Text.Wrap }
    Beam { visible: root.busy; running: root.busy && visible; width: Skin.px(180) }
    Btn { visible: root.action.length > 0; label: root.action; onActivated: root.chosen() }
}
