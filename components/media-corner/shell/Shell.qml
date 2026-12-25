import QtQuick
import Quickshell
import qs.services
import "../ui"
import "../state"

// The window's inside: the rail and the page, and over them, in this order, title pages, the peek, sheets, the player,
// the reader and the opening. Keys always act on the topmost one.
FocusScope {
    id: root

    signal closeAsked()

    readonly property Item upper: {
        if (intro.active) return null
        if (gate.active) return gate
        if (player.active) return player
        if (reader.active) return reader
        if (sheet.active) return sheet
        if (titles.count > 0) return titles.itemAt(titles.count - 1)
        return browse
    }
    property Item lastStop: null

    onUpperChanged: {
        Nav.area = root.upper
        land.restart()
    }
    onWidthChanged: Skin.viewWidth = width
    onHeightChanged: Skin.viewHeight = height

    // The keys land on the new layer once it is laid out; going back returns them to the card they left.
    Timer {
        id: land
        interval: 30
        onTriggered: {
            if (root.upper === browse && root.lastStop) { Nav.focus(root.lastStop); root.lastStop = null }
            else if (root.upper === player || root.upper === reader) root.upper.forceActiveFocus()
            else if (Nav.keys) Nav.start()
            else if (root.upper) root.upper.forceActiveFocus()
        }
    }

    Keys.priority: Keys.AfterItem
    Keys.onPressed: event => {
        if (intro.active) { intro.finish(); event.accepted = true; return }
        const dirs = { [Qt.Key_Left]: "left", [Qt.Key_Right]: "right", [Qt.Key_Up]: "up", [Qt.Key_Down]: "down" }
        event.accepted = true
        if (dirs[event.key]) { Corner.peek = null; Nav.move(dirs[event.key]) }
        else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back || event.key === Qt.Key_Backspace) root.back()
        else if (event.key === Qt.Key_F || event.key === Qt.Key_F11) Corner.set("tv", !Corner.tv)
        else if (event.key === Qt.Key_M) PreviewState.muted = !PreviewState.muted
        else if (event.key === Qt.Key_Slash) Corner.search("")
        else event.accepted = false
    }

    function back(): void {
        if (Corner.peek && !Nav.keys) { Corner.peek = null; return }
        Corner.peek = null
        if (gate.active) { Corner.gateOpen = false; return }
        if (player.active) { PlayerState.stopPlayback(true); return }
        if (reader.active) { ReaderState.close(); return }
        if (Corner.back()) return
        if (Corner.tv) Corner.set("tv", false)
        else root.closeAsked()
    }

    HoverHandler {
        property point was
        cursorShape: Nav.keys ? Qt.BlankCursor : Qt.ArrowCursor
        onPointChanged: {
            const at = point.position
            if (Math.abs(at.x - was.x) + Math.abs(at.y - was.y) > 4) {
                if (was.x || was.y) Nav.keys = false
                was = at
            }
        }
    }

    Rectangle { anchors.fill: parent; color: Skin.room }

    Item {
        id: browse
        anchors.fill: parent
        visible: !titles.covered

        Loader {
            id: page
            anchors { fill: parent; leftMargin: Skin.rail }
            focus: true
            source: Qt.resolvedUrl("../pages/" + ({
                home: "Home", movies: "Browse", series: "Browse", anime: "Browse", read: "Read", live: "Channels",
                new: "Fresh", week: "Week", surprise: "Surprise", mine: "Mine", search: "Search", settings: "Settings"
            })[Corner.place] + ".qml")
            onLoaded: { enter.restart(); land.restart() }
            NumberAnimation { id: enter; target: page.item; property: "opacity"; from: 0; to: 1; duration: Skin.ms(260); easing.type: Easing.OutCubic }
        }
        Rail { id: rail; height: parent.height; onCloseAsked: root.closeAsked() }
    }

    Repeater {
        id: titles
        readonly property bool covered: count > 0 && (itemAt(count - 1)?.settled ?? false)
        model: ScriptModel { values: Corner.titles; objectProp: "uid" }
        Loader {
            id: one
            required property var modelData
            required property int index
            readonly property bool settled: item?.settled ?? false
            anchors.fill: parent
            focus: true
            visible: index >= titles.count - 2
            source: Qt.resolvedUrl("../pages/Title.qml")
            onLoaded: { item.begin(modelData.item, modelData.card, peek.p > 0.5 ? peek.picture : modelData.card); peek.cut() }
            Binding { target: item; property: "front"; value: index === titles.count - 1 && root.upper === one; when: item !== null }
        }
        onItemAdded: if (count === 1 && Nav.keys) root.lastStop = Corner.titles[0].card
    }

    Peek { id: peek; anchors.fill: parent; visible: root.upper === browse || titles.count > 0 }

    component Layer: Loader { anchors.fill: parent; focus: active }
    Layer { id: sheet; active: Corner.watchSheetOpen; source: Qt.resolvedUrl("WatchSheet.qml") }
    Layer { id: reader; active: ReaderState.open; source: Qt.resolvedUrl("../reader/Reader.qml") }
    Layer { id: player; active: PlayerState.builtinOpen; source: Qt.resolvedUrl("../player/Player.qml") }
    Loader {
        active: PlayerState.phase === "playing" && !PlayerState.builtinOpen
        anchors { right: parent.right; bottom: parent.bottom; margins: Skin.px(20) }
        source: Qt.resolvedUrl("../player/Remote.qml")
    }
    Layer { id: gate; active: Corner.gateOpen; source: Qt.resolvedUrl("../pages/Gate.qml") }

    Rectangle {
        id: toast
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Skin.px(34) }
        width: Math.min(said.implicitWidth + Skin.px(36), root.width - Skin.px(80))
        height: said.implicitHeight + Skin.px(22)
        radius: Skin.control
        color: Skin.screen
        opacity: Corner.notice ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Skin.ms(180) } }
        Txt { id: said; anchors.centerIn: parent; width: Math.min(implicitWidth, root.width - Skin.px(116)); role: "label"; wrapMode: Text.Wrap; color: Skin.room; text: Corner.notice || said.text }
        Accessible.role: Accessible.AlertMessage
        Accessible.name: Corner.notice
    }

    Loader {
        id: intro
        anchors.fill: parent
        active: !Corner.introDone && Corner.intro && Corner.motion
        source: Qt.resolvedUrl("Intro.qml")
        function finish(): void { Corner.introDone = true }
        Connections { target: intro.item; function onDone(): void { over.restart() } }
        Timer { id: over; interval: 0; onTriggered: intro.finish() }
    }
    Component.onCompleted: {
        Skin.viewWidth = width
        Skin.viewHeight = height
        if (ProfileStore.loaded) root.greet()
        root.forceActiveFocus()
    }
    function greet(): void { if (Corner.options.askProfile && ProfileStore.profiles.length > 1) Corner.gateOpen = true }
    Connections { target: ProfileStore; function onLoadedChanged(): void { root.greet() } }
}
