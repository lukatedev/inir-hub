import QtQuick
import qs.services
import "../ui"
import "../state"

Column {
    component Flip: Switch { property string key: ""; width: parent.width; on: Corner.options[key]; onActivated: Corner.set(key, !Corner.options[key]) }
    Flip { key: "tv"; label: Translation.tr("Television mode"); detail: Translation.tr("Full screen, with everything larger, for the arrows and Enter. F turns it on and off.") }
    Flip { key: "intro"; label: Translation.tr("Opening"); detail: Translation.tr("The mark that opens the Corner. Any key skips it.") }
    Flip { key: "introSound"; label: Translation.tr("Sound of the opening") }
    Flip { key: "autoPreview"; label: Translation.tr("Trailers by themselves"); detail: SourceStore.detectedTools["yt-dlp"] ? Translation.tr("On the front page and when you rest on a title, without sound.") : Translation.tr("They need yt-dlp, which is not installed on this computer.") }
    Flip { key: "reduceMotion"; label: Translation.tr("Less motion"); detail: Translation.tr("Pages change without flying, and nothing plays by itself.") }
}
