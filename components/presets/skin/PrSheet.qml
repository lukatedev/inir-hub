import QtQuick
import QtQuick.Layouts

// A titled card centred over a dimmed window: what it asks scrolls, its buttons (footer) stay in sight. A click outside
// it emits closed(); the window's Escape does the same. Tab goes round inside it.
FocusScope {
    id: root
    property string title: ""
    property bool open: false
    property real cardWidth: PrSkin.body * 28
    default property alias content: body.data
    property alias footer: foot.data
    // What takes the keyboard when it opens; the first control when there is none.
    property var firstField: null
    signal closed()
    visible: open
    z: 20
    Accessible.role: Accessible.Dialog
    Accessible.name: root.title

    onOpenChanged: if (root.open) focusLater.restart()
    Timer {
        id: focusLater
        interval: 0
        onTriggered: {
            if (!root.open) return;
            if (root.firstField) { root.firstField.focusField(); root.firstField.selectAll(); }
            else card.nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason);
        }
    }

    Keys.onTabPressed: root.step(true)
    Keys.onBacktabPressed: root.step(false)
    function step(forward: bool): void {
        let item = Window.activeFocusItem;
        for (let i = 0; item && i < 500; i += 1) {
            item = item.nextItemInFocusChain(forward);
            let up = item;
            while (up && up !== card) up = up.parent;
            if (up) { item.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason); return; }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: PrSkin.scrim
        MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: root.closed(); onWheel: wheel => wheel.accepted = true }
    }
    Rectangle {
        id: card
        readonly property real room: root.height - PrSkin.pad * 2
        readonly property real frame: PrSkin.pad * 2 + heading.implicitHeight + foot.implicitHeight + PrSkin.gap * 2
        anchors.centerIn: parent
        width: Math.min(root.width - PrSkin.pad * 2, root.cardWidth)
        height: Math.min(card.room, card.frame + body.implicitHeight + PrSkin.small)
        radius: PrSkin.cardRadius
        color: PrSkin.sheet
        border.width: 1
        border.color: PrSkin.edge
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: PrSkin.pad
            spacing: PrSkin.gap
            PrText { id: heading; Layout.fillWidth: true; Layout.leftMargin: PrSkin.small / 2; text: root.title; role: "title"; Accessible.role: Accessible.Heading }
            PrScroll {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout { id: body; width: parent.width; spacing: PrSkin.gap }
            }
            RowLayout { id: foot; Layout.fillWidth: true; spacing: PrSkin.small }
        }
    }
}
