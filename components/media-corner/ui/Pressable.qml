import QtQuick

// Anything that can be chosen: with the pointer, with Enter, or with the arrows and Enter from the sofa.
FocusScope {
    id: root

    readonly property bool navStop: true
    property string zone: "page"
    property string label: ""
    property real radius: Skin.control
    property real ringGap: 3
    property bool ring: true
    readonly property bool hovered: hover.hovered && root.enabled
    readonly property bool cursor: root.activeFocus && Nav.keys
    readonly property bool lit: Nav.keys ? root.cursor : root.hovered
    readonly property bool pressed: tap.pressed
    signal activated()

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.activated()
    activeFocusOnTab: root.enabled

    Keys.onReturnPressed: root.activated()
    Keys.onEnterPressed: root.activated()
    Keys.onSpacePressed: root.activated()
    Keys.onSelectPressed: root.activated()

    HoverHandler {
        id: hover
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ForbiddenCursor
    }
    TapHandler {
        id: tap
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: root.activated()
    }

    Rectangle {
        visible: root.ring && root.cursor
        z: 100
        anchors.fill: parent
        anchors.margins: -Skin.px(root.ringGap)
        radius: root.radius + Skin.px(root.ringGap)
        color: "transparent"
        border.width: Skin.px(3)
        border.color: Skin.screen
    }
}
