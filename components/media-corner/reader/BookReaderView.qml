pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Apple Books-inspired EPUB / TXT / MD Book Reader with typography controls, reading themes, and TOC drawer.
Rectangle {
    id: root
    focus: true

    property bool tocOpen: false
    property bool serifFont: true
    readonly property string themeKey: MediaOptions.bookTheme // "dark" | "paper" | "sepia"
    readonly property color pageBg: themeKey === "paper" ? StudioSkin.readerPaper
        : themeKey === "sepia" ? StudioSkin.readerSepia : StudioSkin.canvas
    readonly property color pageInk: themeKey === "paper" ? StudioSkin.readerPaperInk
        : themeKey === "sepia" ? StudioSkin.readerSepiaInk : StudioSkin.text
    readonly property var currentChapter: (ReaderState.bookChapters.length > 0)
        ? ReaderState.bookChapters[Math.min(ReaderState.bookChapterIndex, ReaderState.bookChapters.length - 1)] : null

    color: root.pageBg

    function goChapter(idx: int): void {
        if (idx < 0 || idx >= ReaderState.bookChapters.length) return
        ReaderState.bookChapterIndex = idx
        scrollArea.contentY = 0
        ReaderState.saveProgress()
    }

    Keys.onLeftPressed: root.goChapter(ReaderState.bookChapterIndex - 1)
    Keys.onRightPressed: root.goChapter(ReaderState.bookChapterIndex + 1)

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Book Reader Header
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
                StButton { label: Translation.tr("Contents"); glyph: "toc"; variant: root.tocOpen ? "brand" : "ghost"; compact: true; onClicked: root.tocOpen = !root.tocOpen }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StText { Layout.fillWidth: true; text: ReaderState.currentItem ? String(ReaderState.currentItem.title || "") : ""; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    StText {
                        text: root.currentChapter
                            ? String(root.currentChapter.title) + " (" + (ReaderState.bookChapterIndex + 1) + "/" + ReaderState.bookChapters.length + ")"
                            : ""
                        role: "micro"
                        color: StudioSkin.muted
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                StPill { label: Translation.tr("Dark"); selected: root.themeKey === "dark"; onClicked: MediaOptions.set("bookTheme", "dark") }
                StPill { label: Translation.tr("Sepia"); selected: root.themeKey === "sepia"; onClicked: MediaOptions.set("bookTheme", "sepia") }
                StPill { label: Translation.tr("Paper"); selected: root.themeKey === "paper"; onClicked: MediaOptions.set("bookTheme", "paper") }

                StButton { label: "A-"; variant: "ghost"; compact: true; onClicked: MediaOptions.set("bookFontScale", Math.max(80, MediaOptions.bookFontScale - 10)) }
                StButton { label: "A+"; variant: "ghost"; compact: true; onClicked: MediaOptions.set("bookFontScale", Math.min(160, MediaOptions.bookFontScale + 10)) }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Optional Table of Contents drawer
            Rectangle {
                visible: root.tocOpen
                Layout.preferredWidth: Math.round(StudioSkin.unit * 18)
                Layout.fillHeight: true
                color: StudioSkin.surface
                Rectangle { anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.right: parent.right; width: 1; color: StudioSkin.edge }

                ListView {
                    anchors.fill: parent
                    anchors.margins: StudioSkin.gapSm
                    clip: true
                    spacing: 4
                    model: ReaderState.bookChapters
                    delegate: Rectangle {
                        id: tocRow
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: Math.round(StudioSkin.unit * 2.6)
                        radius: StudioSkin.radiusSm
                        color: ReaderState.bookChapterIndex === tocRow.index ? StudioSkin.brand : (tm.containsMouse ? StudioSkin.cardHover : "transparent")
                        StText {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: StudioSkin.gapSm
                            text: String(tocRow.modelData.title || Translation.tr("Chapter %1").arg(tocRow.index + 1))
                            role: "meta"
                            color: ReaderState.bookChapterIndex === tocRow.index ? StudioSkin.onBrand : StudioSkin.text
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: tm
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.goChapter(tocRow.index); root.tocOpen = false }
                        }
                    }
                }
            }

            // Main Reading Canvas
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    visible: ReaderState.loading || ReaderState.errorMessage.length > 0
                    anchors.centerIn: parent
                    spacing: StudioSkin.gapSm
                    StIcon { Layout.alignment: Qt.AlignHCenter; glyph: ReaderState.errorMessage.length > 0 ? "error" : "auto_stories"; size: Math.round(StudioSkin.unit * 2.8); color: ReaderState.errorMessage.length > 0 ? StudioSkin.danger : root.pageInk }
                    StText {
                        Layout.alignment: Qt.AlignHCenter
                        text: ReaderState.errorMessage.length > 0 ? ReaderState.errorMessage : Translation.tr("Preparing book…")
                        color: ReaderState.errorMessage.length > 0 ? StudioSkin.danger : root.pageInk
                    }
                }

                Flickable {
                    id: scrollArea
                    visible: !ReaderState.loading && ReaderState.errorMessage.length === 0 && root.currentChapter !== null
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: pageCol.implicitHeight + StudioSkin.padPage * 3
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: StScrollBar {}

                    ColumnLayout {
                        id: pageCol
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: StudioSkin.padPage
                        width: Math.min(scrollArea.width - StudioSkin.padPage * 2, Math.round(StudioSkin.unit * 48))
                        spacing: StudioSkin.gapLg

                        StText {
                            Layout.fillWidth: true
                            text: root.currentChapter ? String(root.currentChapter.title || "") : ""
                            role: "display"
                            color: root.pageInk
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.currentChapter ? String(root.currentChapter.text || "") : ""
                            color: root.pageInk
                            font.family: StudioSkin.fontMain
                            font.pixelSize: Math.round(StudioSkin.fontSubhead * (MediaOptions.bookFontScale / 100.0))
                            lineHeight: 1.65
                            wrapMode: Text.WordWrap
                            textFormat: Text.PlainText
                            renderType: Text.NativeRendering
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: StudioSkin.gapLg
                            StButton {
                                label: Translation.tr("Previous Chapter")
                                glyph: "chevron_left"
                                variant: "secondary"
                                enabled: ReaderState.bookChapterIndex > 0
                                onClicked: root.goChapter(ReaderState.bookChapterIndex - 1)
                            }
                            Item { Layout.fillWidth: true }
                            StButton {
                                label: Translation.tr("Next Chapter")
                                glyph: "chevron_right"
                                variant: "primary"
                                enabled: ReaderState.bookChapterIndex < ReaderState.bookChapters.length - 1
                                onClicked: root.goChapter(ReaderState.bookChapterIndex + 1)
                            }
                        }
                    }
                }
            }
        }
    }
}
