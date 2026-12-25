import QtQuick
import qs.services
import "../ui"
import "../state"

// Everything that can be chosen, a tab for each part of the Corner.
Item {
    id: root

    readonly property var tabs: [
        ["play", Translation.tr("Playing")], ["sources", Translation.tr("Sources")], ["tools", Translation.tr("Programs")],
        ["reading", Translation.tr("Reading")], ["look", Translation.tr("Opening and motion")], ["people", Translation.tr("People")], ["keys", Translation.tr("Keys")]
    ]

    Txt { id: head; x: Skin.margin; y: Skin.px(44); role: "display"; text: Translation.tr("Settings") }
    Column {
        id: menu
        x: Skin.margin
        anchors { top: head.bottom; topMargin: Skin.px(28) }
        width: Skin.px(210)
        spacing: Skin.px(4)
        Repeater {
            model: root.tabs
            Pressable {
                id: tab
                required property var modelData
                readonly property bool on: Corner.settingsTab === modelData[0]
                readonly property bool main: on
                width: parent.width; height: Skin.px(44)
                label: modelData[1]
                zone: "tabs"
                Accessible.role: Accessible.PageTab
                Accessible.selected: on
                onActivated: Corner.settingsTab = modelData[0]
                Rectangle { anchors.fill: parent; radius: tab.radius; color: Skin.light(tab.on ? 0.16 : tab.lit ? 0.08 : 0) }
                Txt { anchors { fill: parent; leftMargin: Skin.px(16) } verticalAlignment: Text.AlignVCenter; role: "label"; size: 15; text: tab.label; color: tab.on || tab.lit ? Skin.screen : Skin.aisle }
            }
        }
    }
    Scroll {
        id: scroll
        anchors { top: head.bottom; topMargin: Skin.px(16); bottom: parent.bottom; left: menu.right; leftMargin: Skin.px(36); right: parent.right }
        contentHeight: (part.item?.height ?? 0) + Skin.px(80)
        Loader {
            id: part
            x: Skin.px(6)
            width: Math.min(scroll.width - Skin.margin - Skin.px(6), Skin.px(860))
            source: Qt.resolvedUrl(({ play: "SetPlaying", sources: "SetSources", tools: "SetPrograms", reading: "SetReading", look: "SetLook", people: "SetPeople", keys: "SetKeys" })[Corner.settingsTab] + ".qml")
            onLoaded: scroll.contentY = 0
        }
    }
}
