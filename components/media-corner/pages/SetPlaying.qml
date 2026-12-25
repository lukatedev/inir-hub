import QtQuick
import qs.services
import "../ui"
import "../state"

Column {
    Setting {
        label: Translation.tr("Play in")
        detail: Translation.tr("Programs show up here once they are installed.")
        key: "defaultPlayer"
        options: SourceStore.allowedPlayers().filter(p => !p.binary || SourceStore.detectedTools[p.binary]).map(p => [p.id, p.binary ? p.label.replace(/ \(.*$/, "") : Translation.tr("This window")])
    }
    Setting {
        label: Translation.tr("Quality of streams")
        detail: Translation.tr("For YouTube, Twitch and Kick.")
        key: "playerMaxQuality"
        options: [["auto", Translation.tr("The best")], ["1080", "1080p"], ["720", "720p"], ["480", "480p"]]
    }
    Setting {
        label: Translation.tr("Subtitles in")
        key: "subtitleLanguage"
        options: [["eng", "en"], ["spa", "es"], ["por", "pt"], ["fre", "fr"], ["deu", "de"], ["ita", "it"], ["jpn", "ja"]].map(l => [l[0], l[1] === "en" ? "English" : Qt.locale(l[1]).nativeLanguageName.replace(/^./, c => c.toUpperCase()).replace(/ .*$/, "")])
    }
    Setting {
        label: Translation.tr("Size of subtitles")
        key: "playerSubSize"
        options: [["sm", Translation.tr("Small")], ["md", Translation.tr("Medium")], ["lg", Translation.tr("Large")], ["xl", Translation.tr("For the sofa")]]
    }
    Item { width: 1; height: Skin.px(10) }
    component Flip: Switch { property string key: ""; width: parent.width; on: Corner.options[key]; onActivated: Corner.set(key, !Corner.options[key]) }
    Flip { key: "subtitleAutoSelect"; label: Translation.tr("Put subtitles on by themselves"); detail: Translation.tr("When a source sends them in your language.") }
    Flip { key: "playerSubPlate"; label: Translation.tr("Dark plate behind subtitles") }
    Flip { key: "playerAutoNext"; label: Translation.tr("Go on to the next episode") }
    Flip { key: "playerMpvHwdec"; label: Translation.tr("Decode with the graphics card in mpv") }
}
