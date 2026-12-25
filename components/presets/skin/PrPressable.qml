import QtQuick

// What every control here that is pressed is made of: mouse, Tab, Enter and Space do the same, the ring shows where the
// keyboard is, and a screen reader hears its name and its role.
Rectangle {
    id: root
    property string name: ""
    property int role: Accessible.Button
    readonly property bool hovered: hover.hovered && root.enabled
    readonly property bool pressed: tap.pressed
    signal clicked()

    activeFocusOnTab: root.enabled
    Accessible.role: root.role
    Accessible.name: root.name
    Accessible.focusable: true
    Accessible.onPressAction: root.press()
    Accessible.onToggleAction: root.press()
    Keys.onSpacePressed: event => root.key(event)
    Keys.onReturnPressed: event => root.key(event)
    Keys.onEnterPressed: event => root.key(event)

    function press(): void { if (root.enabled) root.clicked() }
    function key(event: var): void { if (!event.isAutoRepeat) root.press() }

    HoverHandler { id: hover; enabled: root.opacity > 0; cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ForbiddenCursor }
    TapHandler { id: tap; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.press() }
    PrRing { shown: root.activeFocus; around: root.radius }
}
