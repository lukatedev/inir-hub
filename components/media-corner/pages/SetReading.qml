import QtQuick
import qs.services
import "../ui"
import "../state"

Column {
    Setting { label: Translation.tr("Manga pages"); key: "mangaReadMode"; options: [["webtoon", Translation.tr("In one strip")], ["paged", Translation.tr("Page by page")]] }
    Setting {
        label: Translation.tr("Manga chapters in")
        detail: Translation.tr("Not every title is in every language.")
        key: "mangaLanguage"
        options: [["en", "en"], ["es-la", "es"], ["pt-br", "pt"], ["fr", "fr"], ["de", "de"], ["it", "it"], ["ja", "ja"]].map(l => [l[0], l[1] === "en" ? "English" : Qt.locale(l[1]).nativeLanguageName.replace(/^./, c => c.toUpperCase()).replace(/ .*$/, "")])
    }
    Setting { label: Translation.tr("Book pages"); key: "bookTheme"; options: [["dark", Translation.tr("Dark")], ["paper", Translation.tr("Paper")]] }
    Setting { label: Translation.tr("Size of book text"); key: "bookFontScale"; options: [80, 100, 120, 140, 170].map(n => [n, n + " %"]) }
}
