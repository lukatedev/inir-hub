pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../state"

// Editorial poster/backdrop artwork with real GPU rounded-corner masking (never square corners inside rounded borders!)
// and deterministic bespoke gradient cover fallback.
Item {
    id: root
    property string source: ""
    property string title: ""
    property string kind: "movie"
    property string badgeText: ""
    property bool landscape: false
    property bool highRes: false
    property int cornerRadius: StudioSkin.radiusMd
    readonly property bool ready: img.status === Image.Ready && root.source.length > 0
    readonly property var pal: StudioSkin.posterPalette(root.title + ":" + root.kind)

    // Offscreen rounded mask used by MultiEffect for pixel-exact rounded Image corners
    Rectangle {
        id: cornerMask
        width: root.width
        height: root.height
        radius: root.cornerRadius
        color: "white"
        visible: false
        layer.enabled: true
        layer.smooth: true
    }

    Item {
        id: visualLayer
        anchors.fill: parent
        layer.enabled: root.cornerRadius > 0
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cornerMask
            autoPaddingEnabled: false
        }

        // Bespoke gradient fallback cover art (never flat grey)
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: root.pal.top }
                GradientStop { position: 1.0; color: root.pal.bottom }
            }

            Rectangle {
                width: Math.round(Math.max(parent.width, parent.height) * 0.85)
                height: width
                radius: width / 2
                x: Math.round(parent.width * 0.32)
                y: -Math.round(height * 0.42)
                color: root.pal.accent
                opacity: 0.14
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapXs
                visible: !root.ready

                StIcon {
                    glyph: root.kind === "book" ? "auto_stories"
                        : root.kind === "manga" ? "menu_book"
                        : root.kind === "anime" ? "animation"
                        : root.kind === "video" ? "live_tv"
                        : root.kind === "series" ? "tv" : "movie"
                    size: Math.round(StudioSkin.unit * 2.1)
                    color: root.pal.accent
                }

                Item { Layout.fillHeight: true }

                StText {
                    Layout.fillWidth: true
                    text: root.title
                    role: root.landscape ? "subhead" : "body"
                    font.weight: Font.Bold
                    color: StudioSkin.heroInk
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    wrapMode: Text.WordWrap
                    renderType: Text.QtRendering
                }

                StText {
                    visible: root.badgeText.length > 0
                    text: root.badgeText
                    role: "micro"
                    color: root.pal.accent
                    font.weight: Font.DemiBold
                    renderType: Text.QtRendering
                }
            }
        }

        Image {
            id: img
            anchors.fill: parent
            source: root.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            sourceSize.width: root.highRes ? 1280 : (root.landscape ? StudioSkin.artMaxH : StudioSkin.artMaxW)
            sourceSize.height: root.highRes ? 720 : (root.landscape ? StudioSkin.artMaxW : StudioSkin.artMaxH)
            opacity: root.ready ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: StudioSkin.animMedium } }
        }
    }
}
