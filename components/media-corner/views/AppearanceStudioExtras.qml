pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Custom Theme Creator, Liquid Glass geometry controls, and User Appearance Presets.
ColumnLayout {
    id: root
    spacing: StudioSkin.gapLg

    property string presetNameDraft: ""
    property string customCanvasHex: String(MediaOptions.customThemeObj.canvas || "")
    property string customBrandHex: String(MediaOptions.customThemeObj.brand || "")

    function isHexColor(s: string): bool {
        return /^#[0-9a-fA-F]{6}$/.test(String(s || "").trim())
    }

    // ── CUSTOM THEME STUDIO ──
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: ctCol.implicitHeight + StudioSkin.gapMd * 2
        radius: StudioSkin.radiusMd
        color: StudioSkin.surface
        border.width: 1
        border.color: StudioSkin.glassBorder

        ColumnLayout {
            id: ctCol
            anchors.fill: parent
            anchors.margins: StudioSkin.gapMd
            spacing: StudioSkin.gapMd

            RowLayout {
                Layout.fillWidth: true
                StText { text: Translation.tr("Custom Theme Studio"); role: "heading"; Layout.fillWidth: true }
                StPill {
                    label: MediaOptions.theme === "custom" ? Translation.tr("Active") : Translation.tr("Use Custom")
                    selected: MediaOptions.theme === "custom"
                    onClicked: MediaOptions.applyWithTransition(Translation.tr("Custom Theme"), Translation.tr("Applying your palette"), () => {
                        MediaOptions.set("theme", "custom")
                        ProfileStore.updateProfile(ProfileStore.activeProfile.id, { themeOverride: "" })
                    })
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: StudioSkin.gapSm
                StText { text: Translation.tr("Base Mode"); role: "meta"; color: StudioSkin.muted }
                StPill {
                    label: Translation.tr("Dark")
                    selected: MediaOptions.customThemeObj.dark !== false
                    onClicked: MediaOptions.updateCustomTheme({ dark: true })
                }
                StPill {
                    label: Translation.tr("Light")
                    selected: MediaOptions.customThemeObj.dark === false
                    onClicked: MediaOptions.updateCustomTheme({ dark: false })
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: StudioSkin.gapXs
                StText { text: Translation.tr("Backdrop Palette"); role: "meta"; color: StudioSkin.muted }
                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    Repeater {
                        model: StudioSkin.customCanvasSwatches()
                        delegate: Rectangle {
                            id: cs
                            required property var modelData
                            readonly property bool chosen: MediaOptions.theme === "custom" && String(MediaOptions.customThemeObj.canvas || "") === cs.modelData.canvas
                            width: Math.round(StudioSkin.unit * 8.4)
                            height: Math.round(StudioSkin.unit * 2.6)
                            radius: StudioSkin.radiusPill
                            color: cs.modelData.canvas
                            border.width: cs.chosen ? 2 : 1
                            border.color: cs.chosen ? StudioSkin.brand : StudioSkin.edgeStrong
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: StudioSkin.gapSm
                                anchors.rightMargin: StudioSkin.gapSm
                                spacing: 6
                                Rectangle { width: 12; height: 12; radius: 6; color: cs.modelData.surface; border.width: 1; border.color: StudioSkin.edgeStrong }
                                StText {
                                    Layout.fillWidth: true
                                    text: cs.modelData.name
                                    role: "micro"
                                    font.weight: Font.DemiBold
                                    color: cs.modelData.dark ? StudioSkin.heroInk : StudioSkin.readerPaperInk
                                    elide: Text.ElideRight
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    SoundEffects.playSelect()
                                    MediaOptions.updateCustomTheme({
                                        dark: cs.modelData.dark,
                                        canvas: cs.modelData.canvas,
                                        surface: cs.modelData.surface
                                    })
                                    ProfileStore.updateProfile(ProfileStore.activeProfile.id, { themeOverride: "" })
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: StudioSkin.gapXs
                StText { text: Translation.tr("Brand & Accent Glow"); role: "meta"; color: StudioSkin.muted }
                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapSm
                    Repeater {
                        model: StudioSkin.customBrandSwatches()
                        delegate: Rectangle {
                            id: bs
                            required property var modelData
                            readonly property bool chosen: MediaOptions.theme === "custom" && String(MediaOptions.customThemeObj.brand || "") === bs.modelData.brand
                            width: Math.round(StudioSkin.unit * 8.2)
                            height: Math.round(StudioSkin.unit * 2.5)
                            radius: StudioSkin.radiusPill
                            color: StudioSkin.card
                            border.width: bs.chosen ? 2 : 1
                            border.color: bs.chosen ? bs.modelData.brand : StudioSkin.edge
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: StudioSkin.gapSm
                                anchors.rightMargin: StudioSkin.gapSm
                                spacing: 6
                                Rectangle { width: 12; height: 12; radius: 6; color: bs.modelData.brand }
                                Rectangle { width: 10; height: 10; radius: 5; color: bs.modelData.accent }
                                StText { Layout.fillWidth: true; text: bs.modelData.name; role: "micro"; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    SoundEffects.playSelect()
                                    MediaOptions.updateCustomTheme({
                                        brand: bs.modelData.brand,
                                        accent: bs.modelData.accent
                                    })
                                    ProfileStore.updateProfile(ProfileStore.activeProfile.id, { themeOverride: "" })
                                }
                            }
                        }
                    }
                }
            }

            // Custom hex fine-tuning
            RowLayout {
                Layout.fillWidth: true
                spacing: StudioSkin.gapSm
                StField {
                    Layout.fillWidth: true
                    text: root.customCanvasHex
                    placeholderText: Translation.tr("Canvas hex color")
                    onEdited: v => root.customCanvasHex = v
                }
                StField {
                    Layout.fillWidth: true
                    text: root.customBrandHex
                    placeholderText: Translation.tr("Accent hex color")
                    onEdited: v => root.customBrandHex = v
                }
                StButton {
                    label: Translation.tr("Apply")
                    variant: "brand"
                    compact: true
                    enabled: root.isHexColor(root.customCanvasHex) || root.isHexColor(root.customBrandHex)
                    onClicked: {
                        const patch = {}
                        if (root.isHexColor(root.customCanvasHex)) patch.canvas = root.customCanvasHex.trim()
                        if (root.isHexColor(root.customBrandHex)) {
                            patch.brand = root.customBrandHex.trim()
                            patch.accent = root.customBrandHex.trim()
                        }
                        SoundEffects.playSelect()
                        MediaOptions.updateCustomTheme(patch)
                        ProfileStore.updateProfile(ProfileStore.activeProfile.id, { themeOverride: "" })
                    }
                }
            }
        }
    }

    // ── LIQUID GLASS & GEOMETRY TUNING ──
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: lgCol.implicitHeight + StudioSkin.gapMd * 2
        radius: StudioSkin.radiusMd
        color: StudioSkin.surface
        border.width: 1
        border.color: StudioSkin.glassBorder

        ColumnLayout {
            id: lgCol
            anchors.fill: parent
            anchors.margins: StudioSkin.gapMd
            spacing: StudioSkin.gapMd

            StText { text: Translation.tr("Liquid Glass & Shape"); role: "heading" }

            ColumnLayout {
                spacing: StudioSkin.gapXs
                StText { text: Translation.tr("Glass Translucency"); role: "meta"; color: StudioSkin.muted }
                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    StPill { label: Translation.tr("Airy (60%)"); selected: Math.abs(MediaOptions.glassOpacity - 0.60) < 0.05; onClicked: MediaOptions.set("glassOpacity", 0.60) }
                    StPill { label: Translation.tr("Balanced (80%)"); selected: Math.abs(MediaOptions.glassOpacity - 0.80) < 0.05; onClicked: MediaOptions.set("glassOpacity", 0.80) }
                    StPill { label: Translation.tr("Frosted (92%)"); selected: Math.abs(MediaOptions.glassOpacity - 0.92) < 0.05; onClicked: MediaOptions.set("glassOpacity", 0.92) }
                }
            }

            ColumnLayout {
                spacing: StudioSkin.gapXs
                StText { text: Translation.tr("Sidebar Backdrop Blur"); role: "meta"; color: StudioSkin.muted }
                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    StPill { label: Translation.tr("Off"); selected: MediaOptions.glassBlur < 0.05; onClicked: MediaOptions.set("glassBlur", 0.0) }
                    StPill { label: Translation.tr("Soft"); selected: Math.abs(MediaOptions.glassBlur - 0.28) < 0.08; onClicked: MediaOptions.set("glassBlur", 0.28) }
                    StPill { label: Translation.tr("Medium"); selected: Math.abs(MediaOptions.glassBlur - 0.45) < 0.08; onClicked: MediaOptions.set("glassBlur", 0.45) }
                    StPill { label: Translation.tr("Deep"); selected: MediaOptions.glassBlur >= 0.65; onClicked: MediaOptions.set("glassBlur", 0.72) }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                StText { Layout.fillWidth: true; text: Translation.tr("Specular glass rim highlight") }
                StSwitch { checked: MediaOptions.glassRim; onToggled: MediaOptions.set("glassRim", !MediaOptions.glassRim) }
            }

            ColumnLayout {
                spacing: StudioSkin.gapXs
                StText { text: Translation.tr("Corner Radius Style"); role: "meta"; color: StudioSkin.muted }
                Flow {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    StPill { label: Translation.tr("Sharp"); selected: MediaOptions.cornerStyle === "sharp"; onClicked: MediaOptions.set("cornerStyle", "sharp") }
                    StPill { label: Translation.tr("Balanced"); selected: MediaOptions.cornerStyle === "balanced"; onClicked: MediaOptions.set("cornerStyle", "balanced") }
                    StPill { label: Translation.tr("Rounded"); selected: MediaOptions.cornerStyle === "pill"; onClicked: MediaOptions.set("cornerStyle", "pill") }
                }
            }
        }
    }

    // ── MY APPEARANCE PRESETS ──
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: prCol.implicitHeight + StudioSkin.gapMd * 2
        radius: StudioSkin.radiusMd
        color: StudioSkin.surface
        border.width: 1
        border.color: StudioSkin.glassBorder

        ColumnLayout {
            id: prCol
            anchors.fill: parent
            anchors.margins: StudioSkin.gapMd
            spacing: StudioSkin.gapMd

            StText { text: Translation.tr("My Presets"); role: "heading" }
            StText {
                text: Translation.tr("Save your current theme, Liquid Glass settings, layout and animations to switch anytime.")
                role: "meta"
                color: StudioSkin.muted
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: StudioSkin.gapSm
                StField {
                    Layout.fillWidth: true
                    text: root.presetNameDraft
                    placeholderText: Translation.tr("Preset name (e.g. Late Night Glass)")
                    onEdited: v => root.presetNameDraft = v
                    onAccepted: {
                        if (root.presetNameDraft.trim().length > 0) {
                            SoundEffects.playSelect()
                            MediaOptions.saveAppearancePreset(root.presetNameDraft)
                            root.presetNameDraft = ""
                        }
                    }
                }
                StButton {
                    label: Translation.tr("Save Preset")
                    glyph: "bookmark_add"
                    variant: "brand"
                    compact: true
                    enabled: root.presetNameDraft.trim().length > 0
                    onClicked: {
                        SoundEffects.playSelect()
                        MediaOptions.saveAppearancePreset(root.presetNameDraft)
                        root.presetNameDraft = ""
                    }
                }
            }

            StText {
                visible: MediaOptions.userPresets.length === 0
                text: Translation.tr("No saved presets yet.")
                role: "micro"
                color: StudioSkin.subtle
            }

            Flow {
                visible: MediaOptions.userPresets.length > 0
                Layout.fillWidth: true
                spacing: StudioSkin.gapSm

                Repeater {
                    model: MediaOptions.userPresets
                    delegate: Rectangle {
                        id: pChip
                        required property var modelData
                        implicitWidth: pRow.implicitWidth + StudioSkin.gapMd * 2
                        implicitHeight: StudioSkin.controlH
                        radius: StudioSkin.radiusPill
                        color: StudioSkin.card
                        border.width: 1
                        border.color: StudioSkin.glassBorder

                        RowLayout {
                            id: pRow
                            anchors.centerIn: parent
                            spacing: StudioSkin.gapSm
                            StIcon { glyph: "auto_awesome"; size: Math.round(StudioSkin.fontBody * 1.1); color: StudioSkin.brand }
                            StText { text: String(pChip.modelData.name || "Preset"); role: "meta"; font.weight: Font.DemiBold }
                            StButton {
                                label: Translation.tr("Apply")
                                variant: "secondary"
                                compact: true
                                onClicked: { SoundEffects.playSelect(); MediaOptions.applyAppearancePreset(pChip.modelData) }
                            }
                            StButton {
                                glyph: "delete"
                                variant: "ghost"
                                compact: true
                                onClicked: { SoundEffects.playNav(); MediaOptions.deleteAppearancePreset(String(pChip.modelData.id || "")) }
                            }
                        }
                    }
                }
            }
        }
    }
}
