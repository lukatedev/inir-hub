pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../state"

// Global floating 3D Card & Book Showcase Portal (z: 48 above every view — never clipped, never blocks sibling hover).
// - Movies/Series/Anime: pulls out (+45%), flips 180° in 3D, and smoothly folds back ("se guarda") on deselect.
// - Books: true physical 3D hardcover + 3 staggered turning paper pages opening Right->Left (left spine), closing on deselect.
// - Manga: true physical 3D Japanese volume + 3 staggered turning pages opening Left->Right (right spine), closing on deselect.
Item {
    id: root
    anchors.fill: parent
    z: 48

    property var displayItem: null
    property bool isOpen: false
    property bool isClosing: false

    readonly property var item: root.displayItem
    readonly property bool isBook: root.item !== null && root.item.kind === "book"
    readonly property bool isManga: root.item !== null && root.item.kind === "manga"
    readonly property bool isBookLike: root.isBook || root.isManga
    readonly property bool useFlip: !StudioSkin.reduceMotion && MediaOptions.cardMotion === "flip-step"

    visible: root.displayItem !== null

    // Clamped floating showcase dimensions (always 100% inside window bounds)
    readonly property real targetW: root.isBookLike
        ? Math.min(root.width - 48, Math.max(Math.round(MediaOptions.showcaseW * 2.2), Math.round(StudioSkin.unit * 32)))
        : Math.min(root.width - 48, Math.round(MediaOptions.showcaseW * 1.45))
    readonly property real targetH: root.isBookLike
        ? Math.min(root.height - 48, Math.max(Math.round(MediaOptions.showcaseH * 1.42), Math.round(StudioSkin.unit * 24)))
        : Math.min(root.height - 48, Math.round(MediaOptions.showcaseH * 1.45))

    readonly property real centerX: MediaOptions.showcaseX + MediaOptions.showcaseW / 2
    readonly property real centerY: MediaOptions.showcaseY + MediaOptions.showcaseH / 2
    readonly property real clampedX: Math.max(24, Math.min(root.width - root.targetW - 24, root.centerX - root.targetW / 2))
    readonly property real clampedY: Math.max(24, Math.min(root.height - root.targetH - 24, root.centerY - root.targetH / 2))

    property real animProgress: 0.0
    property real flipAngle: 0.0
    property real coverAngle: 0.0
    property real leaf1Angle: 0.0
    property real leaf2Angle: 0.0
    property real leaf3Angle: 0.0

    Connections {
        target: MediaOptions
        function onShowcaseItemChanged(): void {
            leaveTimer.stop()
            const incoming = MediaOptions.showcaseItem
            if (incoming !== null) {
                cinemaCloseAnim.stop()
                bookCloseAnim.stop()
                root.isClosing = false
                root.displayItem = incoming
                root.isOpen = true
                root.animProgress = 0.0
                root.flipAngle = 0.0
                root.coverAngle = 0.0
                root.leaf1Angle = 0.0
                root.leaf2Angle = 0.0
                root.leaf3Angle = 0.0
                if (incoming.kind === "book" || incoming.kind === "manga") bookOpenAnim.restart()
                else cinemaOpenAnim.restart()
            } else if (root.displayItem !== null && !root.isClosing) {
                root.isOpen = false
                root.isClosing = true
                cinemaOpenAnim.stop()
                bookOpenAnim.stop()
                if (StudioSkin.reduceMotion) {
                    root.displayItem = null
                    root.isClosing = false
                } else if (root.isBookLike) {
                    bookCloseAnim.restart()
                } else {
                    cinemaCloseAnim.restart()
                }
            }
        }
    }

    // Open & fold-back animations for Cinema Cards
    ParallelAnimation {
        id: cinemaOpenAnim
        NumberAnimation { target: root; property: "animProgress"; from: 0.0; to: 1.0; duration: StudioSkin.reduceMotion ? 1 : 300; easing.type: Easing.OutBack }
        NumberAnimation { target: root; property: "flipAngle"; from: 0.0; to: root.useFlip ? 180.0 : 0.0; duration: StudioSkin.reduceMotion ? 1 : 480; easing.type: Easing.InOutCubic }
    }
    ParallelAnimation {
        id: cinemaCloseAnim
        NumberAnimation { target: root; property: "animProgress"; to: 0.0; duration: 170; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "flipAngle"; to: 0.0; duration: 170; easing.type: Easing.InCubic }
        onFinished: {
            if (root.isClosing && MediaOptions.showcaseItem === null) {
                root.displayItem = null
                root.isClosing = false
            }
        }
    }

    // Open & fold-back animations for 3D Books (R->L) and Manga (L->R)
    ParallelAnimation {
        id: bookOpenAnim
        NumberAnimation { target: root; property: "animProgress"; from: 0.0; to: 1.0; duration: StudioSkin.reduceMotion ? 1 : 280; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "coverAngle"; from: 0.0; to: root.isManga ? 180.0 : -180.0; duration: StudioSkin.reduceMotion ? 1 : 480; easing.type: Easing.InOutCubic }
        SequentialAnimation {
            PauseAnimation { duration: StudioSkin.reduceMotion ? 0 : 120 }
            NumberAnimation { target: root; property: "leaf1Angle"; from: 0.0; to: root.isManga ? 176.0 : -176.0; duration: StudioSkin.reduceMotion ? 1 : 420; easing.type: Easing.InOutCubic }
        }
        SequentialAnimation {
            PauseAnimation { duration: StudioSkin.reduceMotion ? 0 : 210 }
            NumberAnimation { target: root; property: "leaf2Angle"; from: 0.0; to: root.isManga ? 174.0 : -174.0; duration: StudioSkin.reduceMotion ? 1 : 420; easing.type: Easing.InOutCubic }
        }
        SequentialAnimation {
            PauseAnimation { duration: StudioSkin.reduceMotion ? 0 : 300 }
            NumberAnimation { target: root; property: "leaf3Angle"; from: 0.0; to: root.isManga ? 172.0 : -172.0; duration: StudioSkin.reduceMotion ? 1 : 420; easing.type: Easing.InOutCubic }
        }
    }
    ParallelAnimation {
        id: bookCloseAnim
        NumberAnimation { target: root; property: "leaf3Angle"; to: 0.0; duration: 130; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "leaf2Angle"; to: 0.0; duration: 150; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "leaf1Angle"; to: 0.0; duration: 170; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "coverAngle"; to: 0.0; duration: 210; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "animProgress"; to: 0.0; duration: 210; easing.type: Easing.InCubic }
        onFinished: {
            if (root.isClosing && MediaOptions.showcaseItem === null) {
                root.displayItem = null
                root.isClosing = false
            }
        }
    }

    function openAction(): void {
        const it = root.item
        MediaOptions.closeShowcase()
        if (!it) return
        SoundEffects.playSelect()
        if (it.kind === "book") ReaderState.openBook(it)
        else if (it.kind === "video") PlayerState.beginWatch(it, null)
        else MediaOptions.openDetail(it)
    }

    Timer {
        id: leaveTimer
        interval: 90
        repeat: false
        onTriggered: {
            if (!MediaOptions.showcaseHovered) MediaOptions.closeShowcase()
        }
    }

    // Purely visual subtle dim backdrop (NEVER blocks mouse hover on adjacent cards underneath!)
    Rectangle {
        anchors.fill: parent
        color: StudioSkin.scrimSoft
        opacity: root.animProgress * 0.45
    }

    // ── MODE A: MOVIES / SERIES / ANIME (+45% 3D 180° FLIP CARD) ──
    Item {
        id: cinemaHost
        visible: root.displayItem !== null && !root.isBookLike
        x: MediaOptions.showcaseX + (root.clampedX - MediaOptions.showcaseX) * root.animProgress
        y: MediaOptions.showcaseY + (root.clampedY - MediaOptions.showcaseY) * root.animProgress
        width: MediaOptions.showcaseW + (root.targetW - MediaOptions.showcaseW) * root.animProgress
        height: MediaOptions.showcaseH + (root.targetH - MediaOptions.showcaseH) * root.animProgress
        opacity: Math.min(1.0, root.animProgress * 2.5)

        transform: Rotation {
            origin.x: cinemaHost.width / 2
            origin.y: cinemaHost.height / 2
            axis { x: 0.03; y: 1; z: 0 }
            angle: root.flipAngle
        }

        // Front face during first 90° of flip
        Item {
            anchors.fill: parent
            visible: root.flipAngle < 90
            PosterArt {
                anchors.fill: parent
                source: root.item ? String((MediaOptions.showcaseLandscape ? (root.item.banner || root.item.image) : (root.item.image || root.item.banner)) || "") : ""
                title: root.item ? String(root.item.title || "") : ""
                kind: root.item ? String(root.item.kind || "movie") : "movie"
                landscape: MediaOptions.showcaseLandscape
                cornerRadius: StudioSkin.radiusLg
            }
            Rectangle { anchors.fill: parent; radius: StudioSkin.radiusLg; color: "transparent"; border.width: 2; border.color: StudioSkin.brand }
        }

        // Back cover face (revealed >= 90°, counter-flipped so never mirrored)
        LiquidGlass {
            id: backCard
            anchors.fill: parent
            visible: !root.useFlip || root.flipAngle >= 90
            cornerRadius: StudioSkin.radiusLg
            tint: StudioSkin.surface
            activeGlow: true
            transform: Scale { xScale: root.useFlip ? -1 : 1; origin.x: backCard.width / 2 }

            PosterArt {
                anchors.fill: parent
                source: root.item ? String(root.item.banner || root.item.image || "") : ""
                title: ""
                kind: root.item ? String(root.item.kind || "movie") : "movie"
                landscape: true
                cornerRadius: StudioSkin.radiusLg
                opacity: 0.16
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: StudioSkin.gapMd
                spacing: StudioSkin.gapXs

                Text {
                    Layout.fillWidth: true
                    text: root.item ? String(root.item.title || "") : ""
                    color: StudioSkin.text
                    font.family: StudioSkin.fontTitle
                    font.pixelSize: StudioSkin.fontSubhead
                    font.weight: Font.Bold
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    renderType: Text.QtRendering
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    StBadge { visible: MediaOptions.showMatchPercent && root.item && root.item.kind !== "video"; text: root.item ? Translation.tr("%1% Match").arg(ProfileStore.matchFor(root.item)) : ""; tone: "match" }
                    StText { visible: Boolean(root.item && root.item.year); text: root.item ? String(root.item.year || "") : ""; role: "micro"; color: StudioSkin.muted }
                    StText { visible: Boolean(root.item && Number(root.item.score) > 0); text: root.item ? "★ " + Number(root.item.score).toFixed(1) : ""; role: "micro"; color: StudioSkin.warning; font.weight: Font.Bold }
                }

                Flow {
                    visible: root.item && Array.isArray(root.item.genres) && root.item.genres.length > 0
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: (root.item && Array.isArray(root.item.genres)) ? root.item.genres.slice(0, 4) : []
                        StBadge { required property string modelData; text: modelData; tone: "brand" }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: (root.item && String(root.item.description || "").length > 0)
                        ? String(root.item.description)
                        : Translation.tr("Open to explore episodes, details and streams.")
                    color: StudioSkin.muted
                    font.family: StudioSkin.fontMain
                    font.pixelSize: StudioSkin.fontMeta
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                    maximumLineCount: 8
                    lineHeight: 1.32
                    textFormat: Text.PlainText
                    renderType: Text.QtRendering
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: StudioSkin.gapXs
                    StButton { Layout.fillWidth: true; label: Translation.tr("Open"); glyph: "play_arrow"; variant: "brand"; compact: true; onClicked: root.openAction() }
                    StButton {
                        glyph: ProfileStore.isInWatchlist(root.item) ? "check" : "add"
                        variant: "secondary"
                        compact: true
                        onClicked: { SoundEffects.playSelect(); if (root.item) ProfileStore.toggleWatchlist(root.item) }
                    }
                    StButton { glyph: "close"; variant: "ghost"; compact: true; onClicked: MediaOptions.closeShowcase() }
                }
            }
        }

        HoverHandler {
            enabled: root.isOpen
            onHoveredChanged: {
                MediaOptions.showcaseHovered = hovered
                if (hovered) leaveTimer.stop()
                else leaveTimer.restart()
            }
        }
    }

    // ── MODE B: TRUE PHYSICAL 3D OPEN-BOOK (R->L) & OPEN-MANGA (L->R) ──
    // Starts closed as a single volume; hardcover swings 0°->±180° around the center spine
    // (dropping behind the incoming leaves past 90°) while 3 staggered paper leaves turn across the spine!
    Item {
        id: bookHost
        visible: root.displayItem !== null && root.isBookLike
        readonly property real halfW: width / 2
        readonly property real closedOffsetX: root.isManga ? 0 : -halfW
        readonly property real startX: MediaOptions.showcaseX + (root.isManga ? 0 : -halfW * 0.45)

        x: bookHost.startX + (root.clampedX - bookHost.startX) * root.animProgress
        y: MediaOptions.showcaseY + (root.clampedY - MediaOptions.showcaseY) * root.animProgress
        width: root.targetW
        height: root.targetH
        scale: 0.72 + 0.28 * root.animProgress
        opacity: Math.min(1.0, root.animProgress * 2.5)

        // 1. Stationary Reading Page (Right half for Book R->L, Left half for Manga L->R)
        Rectangle {
            id: readingPage
            z: 10
            x: root.isManga ? 0 : bookHost.halfW
            y: 0; width: bookHost.halfW; height: bookHost.height
            radius: StudioSkin.radiusMd; color: StudioSkin.surface
            border.width: 1; border.color: StudioSkin.glassBorder

            // Realistic stacked page-edge thickness along the outer margin
            Rectangle { anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.margins: 6; x: root.isManga ? 3 : (parent.width - 7); width: 4; radius: 2; color: StudioSkin.pageEdge; opacity: 0.45 }
            Rectangle { anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.margins: 9; x: root.isManga ? 8 : (parent.width - 11); width: 2; radius: 1; color: StudioSkin.pageEdge; opacity: 0.28 }

            // Inner spine shadow crease
            Rectangle {
                anchors.top: parent.top; anchors.bottom: parent.bottom; x: root.isManga ? (parent.width - 16) : 0; width: 16
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: root.isManga ? "transparent" : StudioSkin.scrimSoft }
                    GradientStop { position: 1.0; color: root.isManga ? StudioSkin.scrimSoft : "transparent" }
                }
            }

            ColumnLayout {
                anchors.fill: parent; anchors.margins: StudioSkin.gapMd
                anchors.leftMargin: root.isManga ? StudioSkin.gapMd + 6 : StudioSkin.gapMd + 8
                anchors.rightMargin: root.isManga ? StudioSkin.gapMd + 8 : StudioSkin.gapMd + 6
                spacing: StudioSkin.gapXs

                RowLayout {
                    Layout.fillWidth: true
                    StBadge { text: root.isManga ? Translation.tr("Manga · L→R") : Translation.tr("Book · R→L"); tone: "brand" }
                    StText { visible: Boolean(root.item && root.item.year); text: root.item ? String(root.item.year || "") : ""; role: "micro"; color: StudioSkin.muted }
                    Item { Layout.fillWidth: true }
                    StButton { glyph: "close"; variant: "ghost"; compact: true; onClicked: MediaOptions.closeShowcase() }
                }

                Text {
                    Layout.fillWidth: true; text: root.item ? String(root.item.title || "") : ""; color: StudioSkin.text
                    font.family: StudioSkin.fontTitle; font.pixelSize: StudioSkin.fontSubhead; font.weight: Font.Bold
                    maximumLineCount: 2; elide: Text.ElideRight; wrapMode: Text.WordWrap; textFormat: Text.PlainText; renderType: Text.QtRendering
                }

                Flow {
                    visible: root.item && Array.isArray(root.item.genres) && root.item.genres.length > 0
                    Layout.fillWidth: true; spacing: 4
                    Repeater { model: (root.item && Array.isArray(root.item.genres)) ? root.item.genres.slice(0, 3) : []; StBadge { required property string modelData; text: modelData } }
                }

                Text {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    text: (root.item && String(root.item.description || "").length > 0) ? String(root.item.description) : Translation.tr("Open to start reading chapters and save your page automatically.")
                    color: StudioSkin.muted; font.family: StudioSkin.fontMain; font.pixelSize: StudioSkin.fontMeta
                    wrapMode: Text.WordWrap; elide: Text.ElideRight; maximumLineCount: 7; lineHeight: 1.36; textFormat: Text.PlainText; renderType: Text.QtRendering
                }

                RowLayout {
                    Layout.fillWidth: true; spacing: StudioSkin.gapXs
                    StButton { Layout.fillWidth: true; label: Translation.tr("Read Now"); glyph: "auto_stories"; variant: "brand"; compact: true; onClicked: root.openAction() }
                    StButton { glyph: ProfileStore.isInWatchlist(root.item) ? "check" : "add"; variant: "secondary"; compact: true; onClicked: { SoundEffects.playSelect(); if (root.item) ProfileStore.toggleWatchlist(root.item) } }
                }
            }
        }

        // 2. Three Staggered Physical Paper Leaves turning across the spine (R->L for Book, L->R for Manga)
        Repeater {
            model: [{ idx: 3, inset: 8, baseZ: 14 }, { idx: 2, inset: 6, baseZ: 16 }, { idx: 1, inset: 4, baseZ: 18 }]
            delegate: Rectangle {
                id: leaf
                required property var modelData
                readonly property real deg: modelData.idx === 1 ? root.leaf1Angle : (modelData.idx === 2 ? root.leaf2Angle : root.leaf3Angle)
                readonly property real absDeg: Math.abs(leaf.deg)
                readonly property real liftShade: Math.sin(leaf.absDeg * Math.PI / 180.0)

                visible: root.coverAngle !== 0 && leaf.absDeg < 168.0
                z: leaf.absDeg > 90 ? (11 + (4 - modelData.idx)) : modelData.baseZ
                x: root.isManga ? modelData.inset : bookHost.halfW; y: modelData.inset
                width: bookHost.halfW - modelData.inset; height: bookHost.height - modelData.inset * 2
                radius: StudioSkin.radiusSm; color: StudioSkin.pageEdge; border.width: 1; border.color: StudioSkin.edge
                opacity: leaf.absDeg > 145 ? Math.max(0.0, (168.0 - leaf.absDeg) / 23.0) : 0.94

                transform: Rotation { origin.x: root.isManga ? leaf.width : 0; origin.y: leaf.height / 2; axis { x: 0.02; y: 1; z: 0 } angle: leaf.deg }

                Column {
                    anchors.fill: parent; anchors.margins: StudioSkin.gapMd; spacing: Math.round(StudioSkin.unit * 0.75); opacity: 0.16
                    Repeater {
                        model: 6
                        Rectangle { required property int index; width: parent.width * (index % 3 === 2 ? 0.62 : 0.9); height: 4; radius: 2; color: StudioSkin.readerPaperInk }
                    }
                }
                Rectangle { anchors.fill: parent; radius: StudioSkin.radiusSm; color: StudioSkin.scrim; opacity: leaf.liftShade * 0.34 }
            }
        }

        // 3. The Physical 3D Hardcover (starts closed on top z:30, swings 0°->±180° around spine,
        //    drops to z:8 past 90° so the turning pages sweep cleanly OVER the inside cover!)
        Item {
            id: coverLeaf
            z: Math.abs(root.coverAngle) > 90 ? 8 : 30
            x: root.isManga ? 0 : bookHost.halfW
            y: 0
            width: bookHost.halfW
            height: bookHost.height
            readonly property real absDeg: Math.abs(root.coverAngle)
            readonly property real liftShade: Math.sin(coverLeaf.absDeg * Math.PI / 180.0)

            transform: Rotation {
                origin.x: root.isManga ? bookHost.halfW : 0
                origin.y: bookHost.height / 2
                axis { x: 0.02; y: 1; z: 0 }
                angle: root.coverAngle
            }

            // OUTER FRONT COVER (0°..90°)
            Item {
                anchors.fill: parent
                visible: coverLeaf.absDeg <= 90

                PosterArt {
                    anchors.fill: parent
                    source: root.item ? String(root.item.image || root.item.banner || "") : ""
                    title: root.item ? String(root.item.title || "") : ""
                    kind: root.item ? String(root.item.kind || "book") : "book"
                    cornerRadius: StudioSkin.radiusMd
                }

                // Spine ridge highlight on the hinge edge
                Rectangle {
                    anchors.top: parent.top; anchors.bottom: parent.bottom
                    x: root.isManga ? (parent.width - 10) : 0
                    width: 10
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: root.isManga ? "transparent" : StudioSkin.scrim }
                        GradientStop { position: 1.0; color: root.isManga ? StudioSkin.scrim : "transparent" }
                    }
                }

                // Dynamic 3D angle shadow
                Rectangle {
                    anchors.fill: parent
                    radius: StudioSkin.radiusMd
                    color: StudioSkin.scrim
                    opacity: coverLeaf.liftShade * 0.32
                }

                Rectangle {
                    anchors.fill: parent
                    radius: StudioSkin.radiusMd
                    color: "transparent"
                    border.width: 2
                    border.color: StudioSkin.brand
                }
            }

            // INSIDE COVER ART PLATE (90°..180°, counter-flipped so NEVER mirrored!)
            Rectangle {
                id: insidePlate
                anchors.fill: parent
                visible: coverLeaf.absDeg > 90
                radius: StudioSkin.radiusMd
                color: StudioSkin.card
                border.width: 1
                border.color: StudioSkin.glassBorder
                transform: Scale { xScale: -1; origin.x: insidePlate.width / 2 }

                // Stacked page thickness along outer edge of opened cover
                Rectangle {
                    anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.margins: 6
                    x: root.isManga ? (parent.width - 7) : 3
                    width: 4; radius: 2; color: StudioSkin.pageEdge; opacity: 0.42
                }

                // Framed cover plate inset inside the opened book/manga
                PosterArt {
                    anchors.fill: parent
                    anchors.margins: StudioSkin.gapMd
                    source: root.item ? String(root.item.image || root.item.banner || "") : ""
                    title: root.item ? String(root.item.title || "") : ""
                    kind: root.item ? String(root.item.kind || "book") : "book"
                    cornerRadius: StudioSkin.radiusSm
                }

                // Inner spine crease shadow
                Rectangle {
                    anchors.top: parent.top; anchors.bottom: parent.bottom
                    x: root.isManga ? 0 : (parent.width - 16)
                    width: 16
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: root.isManga ? StudioSkin.scrimSoft : "transparent" }
                        GradientStop { position: 1.0; color: root.isManga ? "transparent" : StudioSkin.scrimSoft }
                    }
                }
            }
        }

        // Center spine shadow band when spread is open
        Rectangle {
            visible: Math.abs(root.coverAngle) > 95
            z: 25
            anchors.top: parent.top; anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: 14
            opacity: Math.min(1.0, (Math.abs(root.coverAngle) - 95) / 60.0)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: StudioSkin.scrim }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        HoverHandler {
            enabled: root.isOpen
            onHoveredChanged: {
                MediaOptions.showcaseHovered = hovered
                if (hovered) leaveTimer.stop()
                else leaveTimer.restart()
            }
        }
    }
}
