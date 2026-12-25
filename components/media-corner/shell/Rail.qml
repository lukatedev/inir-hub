import QtQuick
import qs.services
import "../ui"
import "../state"

// Every place in the Corner. Signs only, until the pointer or the keys come to it.
Item {
    id: root

    readonly property bool open: Nav.keys ? holds : over.hovered
    property bool holds: false
    signal closeAsked()

    width: root.open ? Skin.px(250) : Skin.rail
    Behavior on width { NumberAnimation { duration: Skin.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Skin.arrive } }
    clip: true

    HoverHandler { id: over }

    // Cards slide under the signs; the dark keeps them readable.
    Rectangle {
        width: Skin.rail
        height: parent.height
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Skin.shade(0.85) }
            GradientStop { position: 0.7; color: Skin.shade(0.6) }
            GradientStop { position: 1; color: Skin.shade(0) }
        }
    }
    Rectangle {
        width: Skin.px(420)
        height: parent.height
        opacity: root.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Skin.ms(220) } }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Skin.shade(0.97) }
            GradientStop { position: 0.55; color: Skin.shade(0.9) }
            GradientStop { position: 1; color: Skin.shade(0) }
        }
    }

    component Place: Pressable {
        id: place
        property string to: ""
        property string icon: ""
        readonly property bool here: place.to.length > 0 && Corner.place === place.to
        zone: "rail"
        width: Skin.px(222)
        height: Skin.px(40)
        x: Skin.px(14)
        ringGap: 0
        onActivated: if (place.to) Corner.go(place.to)
        onActiveFocusChanged: root.holds = place.activeFocus

        Rectangle { anchors.fill: parent; visible: place.lit; radius: place.radius; color: Skin.light(0.1) }
        // The current place wears the corner of the mark.
        Item {
            visible: place.here
            x: Skin.px(4); y: Skin.px(4)
            Rectangle { width: Skin.px(11); height: Skin.px(3); color: Skin.lamp }
            Rectangle { width: Skin.px(3); height: Skin.px(11); color: Skin.lamp }
        }
        Icon {
            id: sign
            x: Skin.px(13)
            anchors.verticalCenter: parent.verticalCenter
            text: place.icon
            fill: place.here ? 1 : 0
            color: place.here || place.lit ? Skin.screen : Skin.aisle
        }
        Txt {
            x: Skin.px(52)
            width: parent.width - x
            anchors.verticalCenter: parent.verticalCenter
            role: "label"
            size: 15
            text: place.label
            color: place.here || place.lit ? Skin.screen : Skin.aisle
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Skin.ms(160) } }
        }
    }

    Column {
        y: Skin.px(18)
        spacing: Skin.px(16)

        Item {
            width: Skin.px(240); height: Skin.px(34)
            Mark { id: mark; x: Skin.px(24); size: Skin.px(28); anchors.verticalCenter: parent.verticalCenter }
            Txt {
                x: Skin.px(66)
                anchors.verticalCenter: parent.verticalCenter
                role: "title"; size: 23
                text: "Media Corner"
                opacity: root.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Skin.ms(160) } }
            }
        }
        Column {
            Place { to: "search"; icon: "search"; label: Translation.tr("Search") }
            Place { to: "home"; icon: "home"; label: Translation.tr("Home") }
        }
        Column {
            Place { to: "movies"; icon: "movie"; label: Translation.tr("Films") }
            Place { to: "series"; icon: "tv"; label: Translation.tr("Series") }
            Place { to: "anime"; icon: "animation"; label: Translation.tr("Anime") }
            Place { to: "read"; icon: "menu_book"; label: Translation.tr("Read") }
            Place { to: "live"; icon: "live_tv"; label: Translation.tr("Channels") }
        }
        Column {
            Place { to: "new"; icon: "local_fire_department"; label: Translation.tr("New and Top 10") }
            Place { to: "week"; icon: "calendar_month"; label: Translation.tr("Calendar") }
            Place { to: "surprise"; icon: "casino"; label: Translation.tr("Surprise me") }
            Place { to: "mine"; icon: "bookmark"; label: Translation.tr("My corner") }
        }
    }
    Column {
        anchors { bottom: parent.bottom; bottomMargin: Skin.px(14) }
        Place {
            icon: "group"
            visible: ProfileStore.profiles.length > 1
            label: ProfileStore.activeProfile?.name ?? ""
            onActivated: Corner.gateOpen = true
        }
        Place { to: "settings"; icon: "settings"; label: Translation.tr("Settings") }
        Place {
            icon: Corner.tv ? "close_fullscreen" : "fullscreen"
            label: Corner.tv ? Translation.tr("Leave TV mode") : Translation.tr("TV mode")
            onActivated: Corner.set("tv", !Corner.tv)
        }
        Place { icon: "close"; label: Translation.tr("Close"); onActivated: root.closeAsked() }
    }
}
