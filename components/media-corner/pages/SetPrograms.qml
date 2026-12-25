import QtQuick
import qs.services
import "../ui"
import "../state"

Column {
    id: root
    spacing: Skin.px(30)
    Component.onCompleted: SourceStore.detectTools()

    Column {
        width: parent.width
        spacing: Skin.px(4)
        Txt { role: "heading"; text: Translation.tr("On this computer"); bottomPadding: Skin.px(8) }
        Repeater {
            model: [
                ["yt-dlp", Translation.tr("Trailers, and YouTube, Twitch and Kick in this window")],
                ["mpv", Translation.tr("Plays what this window cannot, with its controls here")],
                ["streamlink", Translation.tr("A second way into live channels")],
                ["vlc", Translation.tr("Another player")], ["celluloid", Translation.tr("Another player")], ["haruna", Translation.tr("Another player")]
            ]
            Item {
                id: tool
                required property var modelData
                readonly property bool here: Boolean(SourceStore.detectedTools[modelData[0]])
                width: root.width; height: Skin.px(44)
                Txt { width: Skin.px(120); anchors.verticalCenter: parent.verticalCenter; role: "label"; size: 15; text: tool.modelData[0]; color: tool.here ? Skin.screen : Skin.aisle }
                Txt { x: Skin.px(130); width: parent.width - Skin.px(280); anchors.verticalCenter: parent.verticalCenter; role: "small"; color: Skin.aisle; text: tool.modelData[1] }
                Txt { anchors { right: parent.right; verticalCenter: parent.verticalCenter } role: "label"; text: tool.here ? Translation.tr("Ready") : Translation.tr("Not installed"); color: tool.here ? Skin.screen : Skin.aisle }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Skin.rule }
            }
        }
    }
    Column {
        width: parent.width
        spacing: Skin.px(4)
        Txt { role: "heading"; text: Translation.tr("Programs of the community") }
        Txt { width: parent.width; color: Skin.aisle; wrapMode: Text.Wrap; bottomPadding: Skin.px(10); text: Translation.tr("Media Corner neither brings nor installs them. If you installed one yourself you can turn it on here, and its button appears next to your sources. What you do with it is your responsibility.") }
        Repeater {
            model: SourceStore.optionalClis()
            Switch {
                required property var modelData
                readonly property bool here: Boolean(SourceStore.detectedTools[modelData.binary])
                width: root.width
                label: modelData.label
                enabled: here
                opacity: here ? 1 : 0.6
                detail: here ? (modelData.category === "anime" ? Translation.tr("For anime. You choose in a terminal and it plays here.") : Translation.tr("For films and series. Opens in its own window.")) : Translation.tr("Not installed on this computer")
                on: here && SourceStore.isCliEnabled(modelData.id)
                onActivated: SourceStore.toggleCli(modelData.id)
            }
        }
    }
}
