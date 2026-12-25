pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import qs.services
import "../skin"
import "../state"

// Netflix / Apple TV "Who's Watching?" profile gate with custom profile photos and Step-2 taste onboarding.
Rectangle {
    id: root
    color: StudioSkin.canvas

    property bool managing: false
    property bool editorOpen: false
    property bool onboardingOpen: false
    property string editingId: ""
    property string draftName: ""
    property string draftHandle: ""
    property string draftPhoto: ""
    property string draftGlyph: "movie"
    property string draftColor: "crimson"
    property bool draftKids: false

    readonly property var avatarGlyphs: ["movie", "person", "face", "star", "headphones", "auto_stories", "live_tv", "sports_esports"]

    function startCreate(): void {
        root.editingId = ""
        root.draftName = ""
        root.draftHandle = ""
        root.draftPhoto = ""
        root.draftGlyph = "movie"
        root.draftColor = "sapphire"
        root.draftKids = false
        root.editorOpen = true
    }

    function startEdit(profile: var): void {
        root.editingId = profile.id
        root.draftName = profile.name || ""
        root.draftHandle = profile.handle || ""
        root.draftPhoto = profile.photoUrl || ""
        root.draftGlyph = profile.avatarGlyph || "person"
        root.draftColor = profile.avatarColor || "crimson"
        root.draftKids = Boolean(profile.isKids)
        root.editorOpen = true
    }

    function continueFromEditor(): void {
        const clean = root.draftName.trim()
        if (clean.length === 0) return
        if (root.editingId.length > 0) {
            ProfileStore.updateProfile(root.editingId, {
                name: clean,
                handle: root.draftHandle.trim().replace(/^@+/, ""),
                photoUrl: root.draftPhoto.trim(),
                avatarGlyph: root.draftGlyph,
                avatarColor: root.draftColor,
                isKids: root.draftKids
            })
            root.editorOpen = false
        } else {
            // New profile -> step 2 Netflix taste calibration
            root.editorOpen = false
            root.onboardingOpen = true
        }
    }

    function finalizeCreate(picks: var): void {
        const created = ProfileStore.addProfile(
            root.draftName.trim(),
            root.draftGlyph,
            root.draftColor,
            root.draftKids,
            root.draftPhoto.trim(),
            root.draftHandle.trim(),
            picks
        )
        root.onboardingOpen = false
        if (created) ProfileStore.selectProfile(created.id)
    }

    FileDialog {
        id: photoPicker
        title: Translation.tr("Choose profile photo")
        nameFilters: [Translation.tr("Images (*.png *.jpg *.jpeg *.webp)")]
        onAccepted: root.draftPhoto = selectedFile.toString()
    }

    // Main Profile Selection Canvas
    ColumnLayout {
        visible: !root.onboardingOpen
        anchors.centerIn: parent
        width: Math.min(parent.width - StudioSkin.padPage * 2, Math.round(StudioSkin.unit * 58))
        spacing: StudioSkin.gapLg

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: StudioSkin.gapXs
            StText { Layout.alignment: Qt.AlignHCenter; text: Translation.tr("Media Corner"); role: "meta"; color: StudioSkin.brand; font.weight: Font.Bold }
            StText { Layout.alignment: Qt.AlignHCenter; text: root.managing ? Translation.tr("Manage Profiles") : Translation.tr("Who's Watching?"); role: "hero" }
        }

        Flow {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: parent.width
            spacing: StudioSkin.gapLg

            Repeater {
                model: ProfileStore.profiles
                Item {
                    id: tile
                    required property var modelData
                    width: Math.round(StudioSkin.unit * 9.8)
                    height: Math.round(StudioSkin.unit * 13.0)

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: StudioSkin.gapSm

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            width: Math.round(StudioSkin.unit * 8.4)
                            height: width
                            scale: hoverArea.containsMouse ? 1.07 : 1.0
                            Behavior on scale { NumberAnimation { duration: StudioSkin.animFast; easing.type: Easing.OutCubic } }

                            ProfileAvatar {
                                anchors.fill: parent
                                avatarSize: parent.width
                                squareStyle: StudioSkin.layoutMode === "netflix"
                                photoUrl: String(tile.modelData.photoUrl || "")
                                glyph: String(tile.modelData.avatarGlyph || "person")
                                colorId: String(tile.modelData.avatarColor || "crimson")
                                border.width: hoverArea.containsMouse ? 3 : 1
                                border.color: hoverArea.containsMouse ? StudioSkin.text : StudioSkin.glassBorder
                            }

                            StBadge {
                                visible: Boolean(tile.modelData.isKids)
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottomMargin: StudioSkin.gapXs
                                text: Translation.tr("KIDS")
                                tone: "brand"
                            }

                            Rectangle {
                                visible: root.managing
                                anchors.fill: parent
                                radius: StudioSkin.layoutMode === "netflix" ? StudioSkin.radiusMd : width / 2
                                color: StudioSkin.scrimSoft
                                StIcon { anchors.centerIn: parent; glyph: "edit"; size: Math.round(StudioSkin.unit * 2.1); color: StudioSkin.heroInk }
                            }

                            MouseArea {
                                id: hoverArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.managing) root.startEdit(tile.modelData)
                                    else ProfileStore.selectProfile(tile.modelData.id)
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: String(tile.modelData.name || "")
                                role: "subhead"
                                font.weight: hoverArea.containsMouse ? Font.Bold : Font.Medium
                                color: hoverArea.containsMouse ? StudioSkin.text : StudioSkin.muted
                                elide: Text.ElideRight
                            }
                            StText {
                                visible: String(tile.modelData.handle || "").length > 0
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: "@" + String(tile.modelData.handle || "")
                                role: "micro"
                                color: StudioSkin.subtle
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            // Add Profile card
            Item {
                visible: ProfileStore.profiles.length < 10
                width: Math.round(StudioSkin.unit * 9.8)
                height: Math.round(StudioSkin.unit * 13.0)
                ColumnLayout {
                    anchors.fill: parent
                    spacing: StudioSkin.gapSm
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: Math.round(StudioSkin.unit * 8.4)
                        height: width
                        radius: StudioSkin.layoutMode === "netflix" ? StudioSkin.radiusMd : width / 2
                        color: addMouse.containsMouse ? StudioSkin.cardHover : StudioSkin.card
                        border.width: 1
                        border.color: addMouse.containsMouse ? StudioSkin.edgeStrong : StudioSkin.glassBorder
                        StIcon { anchors.centerIn: parent; glyph: "add"; size: Math.round(StudioSkin.unit * 2.8); color: StudioSkin.muted }
                        MouseArea { id: addMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.startCreate() }
                    }
                    StText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: Translation.tr("Add Profile"); role: "subhead"; color: StudioSkin.muted }
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: StudioSkin.gapMd
            StButton {
                label: root.managing ? Translation.tr("Done") : Translation.tr("Manage Profiles")
                glyph: root.managing ? "check" : "tune"
                variant: root.managing ? "primary" : "secondary"
                onClicked: root.managing = !root.managing
            }
        }
    }

    // Step 2: Netflix-style Onboarding
    Loader {
        anchors.fill: parent
        active: root.onboardingOpen
        sourceComponent: Component {
            ProfileOnboarding {
                profileName: root.draftName
                isKids: root.draftKids
                onBackRequested: { root.onboardingOpen = false; root.editorOpen = true }
                onFinished: picks => root.finalizeCreate(picks)
            }
        }
    }

    // Step 1: Profile Creator / Editor Sheet
    StSheet {
        open: root.editorOpen
        title: root.editingId.length > 0 ? Translation.tr("Edit Profile") : Translation.tr("Create Profile")
        sheetWidth: Math.round(StudioSkin.unit * 36)
        onCloseRequested: root.editorOpen = false

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapMd

            ProfileAvatar {
                avatarSize: Math.round(StudioSkin.unit * 5.2)
                photoUrl: root.draftPhoto
                glyph: root.draftGlyph
                colorId: root.draftColor
                border.width: 2
                border.color: StudioSkin.glassBorder
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: StudioSkin.gapXs
                StText { text: Translation.tr("Profile photo"); role: "meta"; color: StudioSkin.muted }
                RowLayout {
                    spacing: StudioSkin.gapXs
                    StButton { label: Translation.tr("Choose Photo"); glyph: "photo_library"; variant: "secondary"; compact: true; onClicked: photoPicker.open() }
                    StButton { visible: root.draftPhoto.length > 0; label: Translation.tr("Remove"); variant: "ghost"; compact: true; onClicked: root.draftPhoto = "" }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapSm
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                StText { text: Translation.tr("Name"); role: "meta"; color: StudioSkin.muted }
                StField { Layout.fillWidth: true; text: root.draftName; placeholderText: Translation.tr("e.g. Cinema, Anime, Kids"); onEdited: val => root.draftName = val; onAccepted: root.continueFromEditor() }
            }
            ColumnLayout {
                Layout.preferredWidth: Math.round(StudioSkin.unit * 12)
                spacing: 4
                StText { text: Translation.tr("Handle"); role: "meta"; color: StudioSkin.muted }
                StField { Layout.fillWidth: true; text: root.draftHandle; placeholderText: "@viewer"; onEdited: val => root.draftHandle = val }
            }
        }

        StText { text: Translation.tr("Fallback icon & color"); role: "meta"; color: StudioSkin.muted }
        Flow {
            Layout.fillWidth: true
            spacing: StudioSkin.gapXs
            Repeater {
                model: root.avatarGlyphs
                StButton { required property string modelData; glyph: modelData; variant: root.draftGlyph === modelData ? "brand" : "secondary"; compact: true; onClicked: root.draftGlyph = modelData }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: StudioSkin.gapSm
            Repeater {
                model: StudioSkin.avatarPalette()
                Rectangle {
                    required property var modelData
                    width: Math.round(StudioSkin.unit * 2.0)
                    height: width
                    radius: width / 2
                    color: modelData.color
                    border.width: root.draftColor === modelData.id ? 3 : 0
                    border.color: StudioSkin.text
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.draftColor = modelData.id }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StText { text: Translation.tr("Kids profile"); font.weight: Font.Medium }
                StText { text: Translation.tr("Hides mature genres and adult content."); role: "meta"; color: StudioSkin.muted }
            }
            StSwitch { checked: root.draftKids; onToggled: root.draftKids = !root.draftKids }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: StudioSkin.gapSm
            StButton {
                visible: root.editingId.length > 0 && ProfileStore.profiles.length > 1
                label: Translation.tr("Delete")
                glyph: "delete"
                variant: "danger"
                onClicked: { ProfileStore.deleteProfile(root.editingId); root.editorOpen = false }
            }
            Item { Layout.fillWidth: true }
            StButton { label: Translation.tr("Cancel"); variant: "ghost"; onClicked: root.editorOpen = false }
            StButton {
                label: root.editingId.length > 0 ? Translation.tr("Save") : Translation.tr("Next: Pick Favorites")
                glyph: root.editingId.length > 0 ? "check" : "arrow_forward"
                variant: "primary"
                enabled: root.draftName.trim().length > 0
                onClicked: root.continueFromEditor()
            }
        }
    }
}
