import QtQuick
import qs.services
import "../ui"
import "../state"

// The person's own keys for the services that ask for one. They stay in a private file on this computer.
Column {
    id: root
    spacing: Skin.px(22)

    Txt { width: parent.width; color: Skin.aisle; wrapMode: Text.Wrap; text: Translation.tr("None is needed to browse, watch or read. Each one is yours, free from its service, and stays in a private file on this computer.") }
    Repeater {
        model: [
            ["youtubeApiKey", "YouTube Data API", Translation.tr("To find channels by their name.")],
            ["twitchClientId", "Twitch Client ID", Translation.tr("To know who is live, together with the token.")],
            ["twitchToken", "Twitch token", ""],
            ["openSubtitlesKey", "OpenSubtitles", Translation.tr("To search subtitles from the player.")]
        ]
        Column {
            id: entry
            required property var modelData
            readonly property bool kept: Corner.secretStatus[modelData[0]] === true
            width: root.width
            spacing: Skin.px(6)
            Row {
                width: parent.width
                spacing: Skin.px(8)
                Field { id: value; width: parent.width - save.width - (wipe.visible ? wipe.width + parent.spacing : 0) - parent.spacing; secret: true; label: entry.modelData[1]; hint: entry.kept ? Translation.tr("Saved. Write another to replace it") : Translation.tr("Paste it here"); onAccepted: save.activated() }
                Btn { id: save; anchors.bottom: parent.bottom; label: Translation.tr("Save"); enabled: value.text.trim().length > 0; onActivated: { Corner.saveSecret(entry.modelData[0], value.text.trim()); value.text = "" } }
                IconBtn { id: wipe; visible: entry.kept; anchors.bottom: parent.bottom; icon: "delete"; label: Translation.tr("Forget this key"); onActivated: Corner.saveSecret(entry.modelData[0], "") }
            }
            Txt { visible: text.length > 0; role: "small"; color: Skin.aisle; text: entry.modelData[2] }
        }
    }
}
