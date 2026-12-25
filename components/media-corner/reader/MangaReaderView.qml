pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Built-in Manga & Webtoon Reader supporting Vertical Webtoon scroll, Single Page (LTR / RTL), and Zoom.
Rectangle {
    id: root
    color: StudioSkin.canvas
    focus: true

    property string mode: MediaOptions.mangaReadMode // "webtoon" | "ltr" | "rtl"
    property real zoom: 1.0

    function nextPage(): void {
        if (ReaderState.currentPage < ReaderState.pages.length - 1) {
            ReaderState.currentPage++
            ReaderState.saveProgress()
        } else if (ReaderState.chapterIndex < ReaderState.chapters.length - 1) {
            ReaderState.loadMangaChapter(ReaderState.chapterIndex + 1)
        }
    }

    function prevPage(): void {
        if (ReaderState.currentPage > 0) {
            ReaderState.currentPage--
            ReaderState.saveProgress()
        } else if (ReaderState.chapterIndex > 0) {
            ReaderState.loadMangaChapter(ReaderState.chapterIndex - 1)
        }
    }

    Keys.onRightPressed: root.mode === "rtl" ? root.prevPage() : root.nextPage()
    Keys.onLeftPressed: root.mode === "rtl" ? root.nextPage() : root.prevPage()
    Keys.onSpacePressed: root.nextPage()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Reader Top Toolbar
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: StudioSkin.navHeight
            color: StudioSkin.surface
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: StudioSkin.edge }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: StudioSkin.padPage
                anchors.rightMargin: StudioSkin.padPage
                spacing: StudioSkin.gapSm

                StButton { label: Translation.tr("Close"); glyph: "arrow_back"; variant: "secondary"; compact: true; onClicked: ReaderState.close() }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StText { Layout.fillWidth: true; text: ReaderState.currentItem ? String(ReaderState.currentItem.title || "") : ""; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    StText {
                        text: ReaderState.chapters.length > 0
                            ? Translation.tr("Chapter %1 of %2 · Page %3 / %4")
                                .arg(ReaderState.chapterIndex + 1).arg(ReaderState.chapters.length)
                                .arg(ReaderState.currentPage + 1).arg(Math.max(1, ReaderState.pages.length))
                            : Translation.tr("Page %1 / %2").arg(ReaderState.currentPage + 1).arg(Math.max(1, ReaderState.pages.length))
                        role: "micro"
                        color: StudioSkin.muted
                    }
                }

                StPill { label: Translation.tr("Webtoon"); selected: root.mode === "webtoon"; onClicked: { root.mode = "webtoon"; MediaOptions.set("mangaReadMode", "webtoon") } }
                StPill { label: Translation.tr("LTR"); selected: root.mode === "ltr"; onClicked: { root.mode = "ltr"; MediaOptions.set("mangaReadMode", "ltr") } }
                StPill { label: Translation.tr("RTL"); selected: root.mode === "rtl"; onClicked: { root.mode = "rtl"; MediaOptions.set("mangaReadMode", "rtl") } }

                StButton { glyph: "zoom_out"; variant: "ghost"; compact: true; onClicked: root.zoom = Math.max(0.6, root.zoom - 0.15) }
                StButton { glyph: "zoom_in"; variant: "ghost"; compact: true; onClicked: root.zoom = Math.min(1.8, root.zoom + 0.15) }

                StButton {
                    visible: ReaderState.chapters.length > 1
                    glyph: "skip_previous"
                    variant: "secondary"
                    compact: true
                    enabled: ReaderState.chapterIndex > 0
                    onClicked: ReaderState.loadMangaChapter(ReaderState.chapterIndex - 1)
                }
                StButton {
                    visible: ReaderState.chapters.length > 1
                    glyph: "skip_next"
                    variant: "secondary"
                    compact: true
                    enabled: ReaderState.chapterIndex < ReaderState.chapters.length - 1
                    onClicked: ReaderState.loadMangaChapter(ReaderState.chapterIndex + 1)
                }
            }
        }

        // Loading / Error state
        Item {
            visible: ReaderState.loading || ReaderState.errorMessage.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            ColumnLayout {
                anchors.centerIn: parent
                spacing: StudioSkin.gapSm
                StIcon { Layout.alignment: Qt.AlignHCenter; glyph: ReaderState.errorMessage.length > 0 ? "error" : "auto_stories"; size: Math.round(StudioSkin.unit * 2.8); color: ReaderState.errorMessage.length > 0 ? StudioSkin.danger : StudioSkin.muted }
                StText {
                    Layout.alignment: Qt.AlignHCenter
                    text: ReaderState.errorMessage.length > 0 ? ReaderState.errorMessage : Translation.tr("Loading chapter pages…")
                    color: ReaderState.errorMessage.length > 0 ? StudioSkin.danger : StudioSkin.muted
                }
            }
        }

        // Mode 1: Vertical Continuous Webtoon Scroll (virtualized ListView)
        ListView {
            visible: !ReaderState.loading && ReaderState.errorMessage.length === 0 && root.mode === "webtoon"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: ReaderState.pages
            ScrollBar.vertical: StScrollBar {}

            onCurrentIndexChanged: if (currentIndex >= 0) ReaderState.currentPage = currentIndex

            delegate: Item {
                id: pageHolder
                required property string modelData
                width: ListView.view.width
                height: Math.max(Math.round(StudioSkin.unit * 24), pageImg.status === Image.Ready ? Math.round(pageImg.implicitHeight * (pageImg.width / Math.max(1, pageImg.implicitWidth))) : Math.round(StudioSkin.unit * 36))

                Image {
                    id: pageImg
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width, Math.round(StudioSkin.unit * 54 * root.zoom))
                    height: parent.height
                    source: pageHolder.modelData
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                }
            }
        }

        // Mode 2: Single Page Paged Reader (LTR / RTL)
        Item {
            visible: !ReaderState.loading && ReaderState.errorMessage.length === 0 && root.mode !== "webtoon"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Image {
                anchors.centerIn: parent
                width: Math.round(parent.width * 0.92 * root.zoom)
                height: Math.round(parent.height * 0.94 * root.zoom)
                source: ReaderState.pages.length > 0 ? String(ReaderState.pages[Math.min(ReaderState.currentPage, ReaderState.pages.length - 1)] || "") : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
            }

            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: StudioSkin.gapMd
                StButton {
                    label: root.mode === "rtl" ? Translation.tr("Next") : Translation.tr("Previous")
                    glyph: "chevron_left"
                    variant: "secondary"
                    onClicked: root.mode === "rtl" ? root.nextPage() : root.prevPage()
                }
                Item { Layout.fillWidth: true }
                StButton {
                    label: root.mode === "rtl" ? Translation.tr("Previous") : Translation.tr("Next")
                    glyph: "chevron_right"
                    variant: "primary"
                    onClicked: root.mode === "rtl" ? root.prevPage() : root.nextPage()
                }
            }
        }
    }
}
