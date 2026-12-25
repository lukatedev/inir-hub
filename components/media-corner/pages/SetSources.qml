import QtQuick
import qs.services
import "../ui"
import "../state"

// Where things play and get read from: what the person has added, and a place to add more.
Column {
    id: root
    spacing: Skin.px(30)

    property string type: "stremio"
    property bool asking: false
    property bool lan: false
    property string error: ""
    property var found: null
    readonly property var types: ({
        "stremio": { name: Translation.tr("Stremio add-on"), hint: "https://…/manifest.json", help: Translation.tr("Finds streams and subtitles for films, series and anime.") },
        "local-folder": { name: Translation.tr("Folder"), hint: "/home/…/Videos", help: Translation.tr("Your own films, comics (CBZ) and books (EPUB).") },
        "web": { name: Translation.tr("Web search"), hint: "https://…?q=%s", help: Translation.tr("A button that searches the title in your browser. %s is where the title goes.") },
        "rss": { name: Translation.tr("RSS feed"), hint: "https://…", help: Translation.tr("Podcasts and video feeds.") },
        "opds": { name: Translation.tr("OPDS library"), hint: "https://…/opds", help: Translation.tr("Books and comics from a server such as Calibre or Kavita.") },
        "suwayomi": { name: "Suwayomi", hint: "http://127.0.0.1:4567", help: Translation.tr("The manga library of your own server.") },
        "json-catalog": { name: Translation.tr("JSON catalogue"), hint: "https://…/catalog.json", help: Translation.tr("A list of titles in Media Corner's own format.") }
    })

    function add(): void {
        const where = address.text.trim()
        if (!where || root.asking) return
        root.error = ""
        if (root.type === "stremio") {
            root.asking = true
            SourceStore.inspectStremioAddon(where, (preview, err) => { root.asking = false; root.error = err; root.found = preview })
            return
        }
        root.error = SourceStore.addGenericSource(root.type, alias.text.trim() || root.types[root.type].name, where, "all", root.lan)
        if (!root.error) root.done()
    }
    function done(): void {
        root.found = null
        address.text = ""
        alias.text = ""
        Corner.say(Translation.tr("Source added"))
        CatalogService.refreshCustomSources()
    }

    Column {
        width: parent.width
        spacing: Skin.px(4)
        Txt { role: "heading"; text: Translation.tr("Your sources"); bottomPadding: Skin.px(6) }
        Txt { visible: SourceStore.list.length === 0; width: parent.width; color: Skin.aisle; wrapMode: Text.Wrap; text: Translation.tr("None yet. Browsing, trailers, manga from MangaDex and books from Project Gutenberg work without any.") }
        Repeater {
            model: SourceStore.list
            Item {
                id: row
                required property var modelData
                required property int index
                width: root.width; height: Skin.px(62)
                Column {
                    anchors { left: parent.left; right: act.left; rightMargin: Skin.px(12); verticalCenter: parent.verticalCenter }
                    spacing: Skin.px(2)
                    Txt { width: parent.width; role: "label"; size: 15; text: row.modelData.alias || row.modelData.name; color: row.modelData.on ? Skin.screen : Skin.aisle }
                    Txt {
                        width: parent.width; role: "small"; color: Skin.aisle
                        text: [root.types[row.modelData.type]?.name ?? row.modelData.type, row.modelData.hasStreams ? Translation.tr("streams") : "", row.modelData.hasSubtitles ? Translation.tr("subtitles") : ""].filter(Boolean).join(", ")
                    }
                }
                Row {
                    id: act
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: Skin.px(6)
                    IconBtn { visible: row.index > 0; plain: true; icon: "arrow_upward"; label: Translation.tr("Ask it earlier"); onActivated: SourceStore.move(row.index, -1) }
                    Choice { anchors.verticalCenter: parent.verticalCenter; label: row.modelData.on ? Translation.tr("On") : Translation.tr("Off"); on: row.modelData.on; onActivated: SourceStore.toggle(row.modelData.id) }
                    IconBtn { plain: true; icon: "delete"; label: Translation.tr("Take it out"); onActivated: gone.restart() }
                }
                Timer { id: gone; interval: 0; onTriggered: SourceStore.remove(row.modelData.id) }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Skin.rule }
            }
        }
        Txt { visible: SourceStore.invalidCount > 0; width: parent.width; color: Skin.exit; wrapMode: Text.Wrap; text: Translation.tr("%1 saved sources could not be read and are left out.").arg(SourceStore.invalidCount) }
    }
    Column {
        width: parent.width
        spacing: Skin.px(14)
        Txt { role: "heading"; text: Translation.tr("Add a source") }
        Flow {
            width: parent.width
            spacing: Skin.px(6)
            Repeater {
                model: Object.keys(root.types)
                Choice { required property string modelData; label: root.types[modelData].name; on: root.type === modelData; onActivated: { root.type = modelData; root.error = ""; root.found = null } }
            }
        }
        Txt { width: parent.width; color: Skin.aisle; wrapMode: Text.Wrap; text: root.types[root.type].help }
        Field { id: address; width: parent.width; label: root.type === "local-folder" ? Translation.tr("Folder") : Translation.tr("Address"); hint: root.types[root.type].hint; onAccepted: root.add() }
        Field { id: alias; visible: root.type !== "stremio"; width: parent.width; label: Translation.tr("Name (optional)"); hint: root.types[root.type].name; onAccepted: root.add() }
        Switch { visible: ["rss", "opds", "json-catalog"].indexOf(root.type) >= 0; width: parent.width; label: Translation.tr("It is on my own network"); on: root.lan; onActivated: root.lan = !root.lan }
        Txt { visible: root.error.length > 0; width: parent.width; text: root.error; color: Skin.exit; wrapMode: Text.Wrap }
        Say {
            visible: root.found !== null
            width: parent.width
            title: root.found?.info.name ?? ""
            detail: [root.found?.info.hasStreams ? Translation.tr("Sends streams.") : "", root.found?.info.hasSubtitles ? Translation.tr("Sends subtitles.") : "", Translation.tr("It will learn which titles you open. Add it only if you trust whoever runs it.")].filter(Boolean).join(" ")
            action: Translation.tr("Add it")
            onChosen: if (SourceStore.addStremioPreview(root.found)) root.done()
        }
        Btn { visible: root.found === null; label: root.asking ? Translation.tr("Asking it what it has") : root.type === "stremio" ? Translation.tr("Look at it first") : Translation.tr("Add it"); enabled: !root.asking && address.text.trim().length > 0; onActivated: root.add() }
    }
}
