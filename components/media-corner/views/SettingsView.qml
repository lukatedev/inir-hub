pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Unified Settings Studio: Appearance & Effects, Performance, Player & OpenSubtitles, Accessibility, and Sources.
ColumnLayout {
    id: root
    spacing: 0

    property string openSubKeyDraft: ""

    readonly property var tabs: [
        { id: "appearance",    label: Translation.tr("Appearance"),    glyph: "palette" },
        { id: "performance",   label: Translation.tr("Performance"),   glyph: "speed" },
        { id: "player",        label: Translation.tr("Player"),        glyph: "smart_display" },
        { id: "accessibility", label: Translation.tr("Accessibility"), glyph: "accessibility" },
        { id: "sources",       label: Translation.tr("Sources"),       glyph: "extension" }
    ]

    // Clean top tab strip
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: StudioSkin.padPage
        Layout.rightMargin: StudioSkin.padPage
        Layout.topMargin: StudioSkin.gapMd
        Layout.bottomMargin: StudioSkin.gapSm
        spacing: StudioSkin.gapXs

        Repeater {
            model: root.tabs
            StPill {
                required property var modelData
                label: modelData.label
                glyph: modelData.glyph
                selected: MediaOptions.settingsTab === modelData.id
                onClicked: MediaOptions.settingsTab = modelData.id
            }
        }
        Item { Layout.fillWidth: true }
    }

    // Sources tab delegates cleanly to SourcesView
    Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: active
        active: MediaOptions.settingsTab === "sources"
        sourceComponent: Component { SourcesView {} }
    }

    // Appearance, Performance, Player, Accessibility tabs
    Flickable {
        visible: MediaOptions.settingsTab !== "sources"
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: width
        contentHeight: bodyCol.implicitHeight + StudioSkin.padPage * 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: StScrollBar {}

        ColumnLayout {
            id: bodyCol
            x: StudioSkin.padPage
            y: StudioSkin.gapSm
            width: parent.width - StudioSkin.padPage * 2
            spacing: StudioSkin.gapLg

            // ── TAB 1: APPEARANCE & EFFECTS ──
            ColumnLayout {
                visible: MediaOptions.settingsTab === "appearance"
                Layout.fillWidth: true
                spacing: StudioSkin.gapLg

                StText { text: Translation.tr("Appearance & Effects"); role: "display" }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: thCol.implicitHeight + StudioSkin.gapMd * 2
                    radius: StudioSkin.radiusMd
                    color: StudioSkin.surface
                    border.width: 1
                    border.color: StudioSkin.glassBorder

                    ColumnLayout {
                        id: thCol
                        anchors.fill: parent
                        anchors.margins: StudioSkin.gapMd
                        spacing: StudioSkin.gapMd

                        StText { text: Translation.tr("Cinema Theme"); role: "heading" }
                        Flow {
                            Layout.fillWidth: true
                            spacing: StudioSkin.gapMd
                            Repeater {
                                model: StudioSkin.themeList()
                                Rectangle {
                                    id: sw
                                    required property var modelData
                                    readonly property bool chosen: MediaOptions.theme === sw.modelData.id
                                    width: Math.round(StudioSkin.unit * 14)
                                    height: Math.round(StudioSkin.unit * 7.2)
                                    radius: StudioSkin.radiusMd
                                    color: sw.modelData.canvas
                                    border.width: sw.chosen ? 2 : 1
                                    border.color: sw.chosen ? StudioSkin.brand : sw.modelData.edge

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: StudioSkin.gapSm
                                        spacing: 4
                                        RowLayout {
                                            spacing: StudioSkin.gapXs
                                            Rectangle { width: 14; height: 14; radius: 7; color: sw.modelData.brand }
                                            Rectangle { width: 14; height: 14; radius: 7; color: sw.modelData.accent }
                                            Item { Layout.fillWidth: true }
                                            StIcon { visible: sw.chosen; glyph: "check_circle"; color: sw.modelData.brand; size: Math.round(StudioSkin.fontBody * 1.3) }
                                        }
                                        Item { Layout.fillHeight: true }
                                        StText { text: sw.modelData.name; role: "meta"; font.weight: Font.Bold; color: sw.modelData.text; elide: Text.ElideRight; Layout.fillWidth: true }
                                        StText { text: sw.modelData.tagline; role: "micro"; color: sw.modelData.muted; elide: Text.ElideRight; Layout.fillWidth: true }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            const t = sw.modelData
                                            MediaOptions.applyWithTransition(t.name, t.tagline, () => {
                                                MediaOptions.set("theme", t.id)
                                                ProfileStore.updateProfile(ProfileStore.activeProfile.id, { themeOverride: "" })
                                            })
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: fxCol.implicitHeight + StudioSkin.gapMd * 2
                    radius: StudioSkin.radiusMd
                    color: StudioSkin.surface
                    border.width: 1
                    border.color: StudioSkin.glassBorder

                    ColumnLayout {
                        id: fxCol
                        anchors.fill: parent
                        anchors.margins: StudioSkin.gapMd
                        spacing: StudioSkin.gapMd

                        StText { text: Translation.tr("Layout, Liquid Glass & Transitions"); role: "heading" }

                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Liquid Glass surfaces") }
                            StSwitch { checked: MediaOptions.liquidGlass; onToggled: MediaOptions.set("liquidGlass", !MediaOptions.liquidGlass) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Ambient cinema glow") }
                            StSwitch { checked: MediaOptions.ambientGlow; onToggled: MediaOptions.set("ambientGlow", !MediaOptions.ambientGlow) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Live video previews on hover/dwell") }
                            StSwitch { checked: MediaOptions.autoPreview; onToggled: MediaOptions.set("autoPreview", !MediaOptions.autoPreview) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Interface sound effects (Netflix style)") }
                            StSwitch { checked: MediaOptions.soundEffects; onToggled: MediaOptions.set("soundEffects", !MediaOptions.soundEffects) }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Card Navigation Animation"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: Translation.tr("3D Shelf Flip (+45%)"); selected: MediaOptions.cardMotion === "flip-step"; onClicked: MediaOptions.set("cardMotion", "flip-step") }
                                StPill { label: Translation.tr("Apple Float"); selected: MediaOptions.cardMotion === "float-zoom"; onClicked: MediaOptions.set("cardMotion", "float-zoom") }
                                StPill { label: Translation.tr("Cinema Pop"); selected: MediaOptions.cardMotion === "carousel-pop"; onClicked: MediaOptions.set("cardMotion", "carousel-pop") }
                                StPill { label: Translation.tr("Subtle"); selected: MediaOptions.cardMotion === "subtle"; onClicked: MediaOptions.set("cardMotion", "subtle") }
                                StPill { label: Translation.tr("Off"); selected: MediaOptions.cardMotion === "none"; onClicked: MediaOptions.set("cardMotion", "none") }
                            }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Card Synopsis Reveal Delay"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: Translation.tr("Instant (0.25s)"); selected: MediaOptions.cardHoverDelayMs === 250; onClicked: MediaOptions.set("cardHoverDelayMs", 250) }
                                StPill { label: "1.0s"; selected: MediaOptions.cardHoverDelayMs === 1000; onClicked: MediaOptions.set("cardHoverDelayMs", 1000) }
                                StPill { label: "2.0s"; selected: MediaOptions.cardHoverDelayMs === 2000; onClicked: MediaOptions.set("cardHoverDelayMs", 2000) }
                                StPill { label: "3.0s"; selected: MediaOptions.cardHoverDelayMs === 3000; onClicked: MediaOptions.set("cardHoverDelayMs", 3000) }
                                StPill { label: "4.0s"; selected: MediaOptions.cardHoverDelayMs === 4000; onClicked: MediaOptions.set("cardHoverDelayMs", 4000) }
                                StPill { label: Translation.tr("Off"); selected: MediaOptions.cardHoverDelayMs === 0; onClicked: MediaOptions.set("cardHoverDelayMs", 0) }
                            }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Layout Style"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: "VisionOS Glass"; selected: MediaOptions.layoutMode === "vision-glass"; onClicked: MediaOptions.applyWithTransition("VisionOS Glass", Translation.tr("Spatial liquid glass"), () => MediaOptions.set("layoutMode", "vision-glass")) }
                                StPill { label: "Netflix Pure"; selected: MediaOptions.layoutMode === "netflix"; onClicked: MediaOptions.applyWithTransition("Netflix Pure", Translation.tr("Pure theatre mode"), () => MediaOptions.set("layoutMode", "netflix")) }
                                StPill { label: "Apple TV+"; selected: MediaOptions.layoutMode === "apple-tv"; onClicked: MediaOptions.applyWithTransition("Apple TV+", Translation.tr("Widescreen cinema"), () => MediaOptions.set("layoutMode", "apple-tv")) }
                            }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Title Page Transition"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: Translation.tr("Cinema Zoom"); selected: MediaOptions.detailTransition === "cinema"; onClicked: MediaOptions.set("detailTransition", "cinema") }
                                StPill { label: Translation.tr("Slide"); selected: MediaOptions.detailTransition === "slide"; onClicked: MediaOptions.set("detailTransition", "slide") }
                                StPill { label: Translation.tr("Fade"); selected: MediaOptions.detailTransition === "fade"; onClicked: MediaOptions.set("detailTransition", "fade") }
                                StPill { label: Translation.tr("Instant"); selected: MediaOptions.detailTransition === "none"; onClicked: MediaOptions.set("detailTransition", "none") }
                            }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Poster & Grid Size"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: Translation.tr("Compact"); selected: MediaOptions.gridDensity === "compact"; onClicked: MediaOptions.set("gridDensity", "compact") }
                                StPill { label: Translation.tr("Comfortable"); selected: MediaOptions.gridDensity === "comfortable"; onClicked: MediaOptions.set("gridDensity", "comfortable") }
                                StPill { label: Translation.tr("Cinema"); selected: MediaOptions.gridDensity === "cinema"; onClicked: MediaOptions.set("gridDensity", "cinema") }
                            }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Hero Billboard"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: Translation.tr("Cinematic"); selected: MediaOptions.heroSize === "cinematic"; onClicked: MediaOptions.set("heroSize", "cinematic") }
                                StPill { label: Translation.tr("Compact"); selected: MediaOptions.heroSize === "compact"; onClicked: MediaOptions.set("heroSize", "compact") }
                                StPill { label: Translation.tr("Hidden"); selected: MediaOptions.heroSize === "hidden"; onClicked: MediaOptions.set("heroSize", "hidden") }
                            }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Card Aspect Ratio"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: Translation.tr("Auto"); selected: MediaOptions.cardAspect === "auto"; onClicked: MediaOptions.set("cardAspect", "auto") }
                                StPill { label: Translation.tr("Posters (2:3)"); selected: MediaOptions.cardAspect === "poster"; onClicked: MediaOptions.set("cardAspect", "poster") }
                                StPill { label: Translation.tr("Widescreen (16:9)"); selected: MediaOptions.cardAspect === "landscape"; onClicked: MediaOptions.set("cardAspect", "landscape") }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Show Match % badges") }
                            StSwitch { checked: MediaOptions.showMatchPercent; onToggled: MediaOptions.set("showMatchPercent", !MediaOptions.showMatchPercent) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Show profile selector on launch") }
                            StSwitch { checked: MediaOptions.showProfileGate; onToggled: MediaOptions.set("showProfileGate", !MediaOptions.showProfileGate) }
                        }
                    }
                }

                AppearanceStudioExtras { Layout.fillWidth: true }
            }

            // ── TAB 2: PERFORMANCE ──
            ColumnLayout {
                visible: MediaOptions.settingsTab === "performance"
                Layout.fillWidth: true
                spacing: StudioSkin.gapLg

                StText { text: Translation.tr("Performance"); role: "display" }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: perfCol.implicitHeight + StudioSkin.gapMd * 2
                    radius: StudioSkin.radiusMd
                    color: StudioSkin.surface
                    border.width: 1
                    border.color: StudioSkin.glassBorder

                    ColumnLayout {
                        id: perfCol
                        anchors.fill: parent
                        anchors.margins: StudioSkin.gapMd
                        spacing: StudioSkin.gapMd

                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Interface animations & transitions") }
                            StSwitch { checked: MediaOptions.perfAnimations; onToggled: MediaOptions.set("perfAnimations", !MediaOptions.perfAnimations) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Liquid Glass lighting effects") }
                            StSwitch { checked: MediaOptions.perfGlassEffects; onToggled: MediaOptions.set("perfGlassEffects", !MediaOptions.perfGlassEffects) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Auto-play live trailer previews") }
                            StSwitch { checked: MediaOptions.autoPreview; onToggled: MediaOptions.set("autoPreview", !MediaOptions.autoPreview) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("UI sound effects") }
                            StSwitch { checked: MediaOptions.soundEffects; onToggled: MediaOptions.set("soundEffects", !MediaOptions.soundEffects) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Hero billboard auto-rotation") }
                            StSwitch { checked: MediaOptions.perfHeroAutoplay; onToggled: MediaOptions.set("perfHeroAutoplay", !MediaOptions.perfHeroAutoplay) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Animated skeleton shimmer") }
                            StSwitch { checked: MediaOptions.perfSkeletonShimmer; onToggled: MediaOptions.set("perfSkeletonShimmer", !MediaOptions.perfSkeletonShimmer) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Low-memory artwork resolution") }
                            StSwitch { checked: MediaOptions.perfLowResArt; onToggled: MediaOptions.set("perfLowResArt", !MediaOptions.perfLowResArt) }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Skeleton pre-load window"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: "1.0s"; selected: MediaOptions.perfSkeletonDelayMs === 1000; onClicked: MediaOptions.set("perfSkeletonDelayMs", 1000) }
                                StPill { label: "0.5s"; selected: MediaOptions.perfSkeletonDelayMs === 500; onClicked: MediaOptions.set("perfSkeletonDelayMs", 500) }
                                StPill { label: Translation.tr("Instant"); selected: MediaOptions.perfSkeletonDelayMs === 0; onClicked: MediaOptions.set("perfSkeletonDelayMs", 0) }
                            }
                        }
                    }
                }
            }

            // ── TAB 3: PLAYER & OPENSUBTITLES ──
            ColumnLayout {
                visible: MediaOptions.settingsTab === "player"
                Layout.fillWidth: true
                spacing: StudioSkin.gapLg

                StText { text: Translation.tr("Player & Subtitles"); role: "display" }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: plCol.implicitHeight + StudioSkin.gapMd * 2
                    radius: StudioSkin.radiusMd
                    color: StudioSkin.surface
                    border.width: 1
                    border.color: StudioSkin.glassBorder

                    ColumnLayout {
                        id: plCol
                        anchors.fill: parent
                        anchors.margins: StudioSkin.gapMd
                        spacing: StudioSkin.gapMd

                        StText { text: Translation.tr("Playback Engine"); role: "heading" }
                        Flow {
                            Layout.fillWidth: true
                            spacing: StudioSkin.gapXs
                            Repeater {
                                model: SourceStore.allowedPlayers()
                                StPill {
                                    required property var modelData
                                    readonly property bool ok: modelData.id === "builtin" || Boolean(SourceStore.detectedTools[modelData.binary])
                                    label: modelData.label
                                    selected: MediaOptions.defaultPlayer === modelData.id
                                    enabled: ok
                                    onClicked: MediaOptions.set("defaultPlayer", modelData.id)
                                }
                            }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Max Stream Resolution"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: Translation.tr("Auto"); selected: MediaOptions.playerMaxQuality === "auto"; onClicked: MediaOptions.set("playerMaxQuality", "auto") }
                                StPill { label: "1080p"; selected: MediaOptions.playerMaxQuality === "1080"; onClicked: MediaOptions.set("playerMaxQuality", "1080") }
                                StPill { label: "720p"; selected: MediaOptions.playerMaxQuality === "720"; onClicked: MediaOptions.set("playerMaxQuality", "720") }
                                StPill { label: "480p"; selected: MediaOptions.playerMaxQuality === "480"; onClicked: MediaOptions.set("playerMaxQuality", "480") }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Hardware decoding (mpv)") }
                            StSwitch { checked: MediaOptions.playerMpvHwdec; onToggled: MediaOptions.set("playerMpvHwdec", !MediaOptions.playerMpvHwdec) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Auto-play next episode prompt") }
                            StSwitch { checked: MediaOptions.playerAutoNext; onToggled: MediaOptions.set("playerAutoNext", !MediaOptions.playerAutoNext) }
                        }

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Skip Intro Duration"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: "60s"; selected: MediaOptions.playerIntroSkipSec === 60; onClicked: MediaOptions.set("playerIntroSkipSec", 60) }
                                StPill { label: "85s"; selected: MediaOptions.playerIntroSkipSec === 85; onClicked: MediaOptions.set("playerIntroSkipSec", 85) }
                                StPill { label: "90s"; selected: MediaOptions.playerIntroSkipSec === 90; onClicked: MediaOptions.set("playerIntroSkipSec", 90) }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: StudioSkin.edge }

                        StText { text: Translation.tr("Subtitles & OpenSubtitles"); role: "heading" }
                        Flow {
                            Layout.fillWidth: true
                            spacing: StudioSkin.gapXs
                            StPill { label: "English"; selected: MediaOptions.subtitleLanguage === "eng"; onClicked: MediaOptions.set("subtitleLanguage", "eng") }
                            StPill { label: "Español"; selected: MediaOptions.subtitleLanguage === "spa"; onClicked: MediaOptions.set("subtitleLanguage", "spa") }
                            StPill { label: "Português"; selected: MediaOptions.subtitleLanguage === "por"; onClicked: MediaOptions.set("subtitleLanguage", "por") }
                            StPill { label: "Français"; selected: MediaOptions.subtitleLanguage === "fre"; onClicked: MediaOptions.set("subtitleLanguage", "fre") }
                            StPill { label: "日本語"; selected: MediaOptions.subtitleLanguage === "jpn"; onClicked: MediaOptions.set("subtitleLanguage", "jpn") }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: StudioSkin.gapSm
                            StText { text: Translation.tr("Subtitle Size"); role: "meta"; color: StudioSkin.muted }
                            StPill { label: "S"; selected: MediaOptions.playerSubSize === "sm"; onClicked: MediaOptions.set("playerSubSize", "sm") }
                            StPill { label: "M"; selected: MediaOptions.playerSubSize === "md"; onClicked: MediaOptions.set("playerSubSize", "md") }
                            StPill { label: "L"; selected: MediaOptions.playerSubSize === "lg"; onClicked: MediaOptions.set("playerSubSize", "lg") }
                            StPill { label: "XL"; selected: MediaOptions.playerSubSize === "xl"; onClicked: MediaOptions.set("playerSubSize", "xl") }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: StudioSkin.gapSm
                            StText { text: Translation.tr("Subtitle Backdrop"); role: "meta"; color: StudioSkin.muted }
                            StPill { label: Translation.tr("Translucent"); selected: MediaOptions.playerSubBackdrop === "translucent"; onClicked: MediaOptions.set("playerSubBackdrop", "translucent") }
                            StPill { label: Translation.tr("Opaque"); selected: MediaOptions.playerSubBackdrop === "opaque"; onClicked: MediaOptions.set("playerSubBackdrop", "opaque") }
                            StPill { label: Translation.tr("None"); selected: MediaOptions.playerSubBackdrop === "none"; onClicked: MediaOptions.set("playerSubBackdrop", "none") }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: StudioSkin.gapSm
                            StField {
                                Layout.fillWidth: true
                                echoMode: TextInput.Password
                                text: root.openSubKeyDraft
                                placeholderText: MediaOptions.secretStatus.openSubtitlesKey ? Translation.tr("OpenSubtitles key connected") : Translation.tr("OpenSubtitles API key")
                                onEdited: v => root.openSubKeyDraft = v
                            }
                            StButton { label: Translation.tr("Save"); variant: "brand"; compact: true; onClicked: { MediaOptions.saveSecret("openSubtitlesKey", root.openSubKeyDraft); root.openSubKeyDraft = "" } }
                        }
                    }
                }
            }

            // ── TAB 4: ACCESSIBILITY ──
            ColumnLayout {
                visible: MediaOptions.settingsTab === "accessibility"
                Layout.fillWidth: true
                spacing: StudioSkin.gapLg

                StText { text: Translation.tr("Accessibility"); role: "display" }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: a11yCol.implicitHeight + StudioSkin.gapMd * 2
                    radius: StudioSkin.radiusMd
                    color: StudioSkin.surface
                    border.width: 1
                    border.color: StudioSkin.glassBorder

                    ColumnLayout {
                        id: a11yCol
                        anchors.fill: parent
                        anchors.margins: StudioSkin.gapMd
                        spacing: StudioSkin.gapMd

                        ColumnLayout {
                            spacing: StudioSkin.gapXs
                            StText { text: Translation.tr("Text Size"); role: "meta"; color: StudioSkin.muted }
                            Flow {
                                Layout.fillWidth: true
                                spacing: StudioSkin.gapXs
                                StPill { label: "90%"; selected: MediaOptions.a11yTextScale === 90; onClicked: MediaOptions.set("a11yTextScale", 90) }
                                StPill { label: "100%"; selected: MediaOptions.a11yTextScale === 100; onClicked: MediaOptions.set("a11yTextScale", 100) }
                                StPill { label: "115%"; selected: MediaOptions.a11yTextScale === 115; onClicked: MediaOptions.set("a11yTextScale", 115) }
                                StPill { label: "130%"; selected: MediaOptions.a11yTextScale === 130; onClicked: MediaOptions.set("a11yTextScale", 130) }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("High contrast borders & text") }
                            StSwitch { checked: MediaOptions.a11yHighContrast; onToggled: MediaOptions.set("a11yHighContrast", !MediaOptions.a11yHighContrast) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("Reduce motion") }
                            StSwitch { checked: MediaOptions.a11yReduceMotion; onToggled: MediaOptions.set("a11yReduceMotion", !MediaOptions.a11yReduceMotion) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StText { Layout.fillWidth: true; text: Translation.tr("High-visibility subtitles (Large + Opaque)") }
                            StSwitch {
                                checked: MediaOptions.playerSubSize === "xl" && MediaOptions.playerSubBackdrop === "opaque"
                                onToggled: {
                                    MediaOptions.set("playerSubSize", MediaOptions.playerSubSize === "xl" ? "md" : "xl")
                                    MediaOptions.set("playerSubBackdrop", MediaOptions.playerSubBackdrop === "opaque" ? "translucent" : "opaque")
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
