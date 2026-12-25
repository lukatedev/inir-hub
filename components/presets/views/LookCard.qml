import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../logic/StoreLogic.js" as Files

// One preset of the gallery: its miniature, its name, and whether it is on now. The gallery has the keyboard, not the card.
PrPressable {
    id: root
    required property var preset
    // How many settings applying it would change, -1 while that is not known.
    property int differs: -1
    property bool chosen: false
    property bool keyed: false
    property bool showFolder: false
    readonly property bool worn: root.differs === 0
    readonly property color ink: root.chosen ? PrSkin.rowOnInk : PrSkin.text

    activeFocusOnTab: false
    role: Accessible.ListItem
    name: [root.preset.name, root.worn ? Translation.tr("On now") : "", root.preset.pinned ? Translation.tr("Pinned") : ""].filter(t => t !== "").join(", ")
    Accessible.selectable: true
    Accessible.selected: root.chosen
    implicitHeight: content.implicitHeight + PrSkin.small * 2
    radius: PrSkin.cardRadius
    color: root.chosen ? PrSkin.rowOn : root.hovered ? PrSkin.hover : "transparent"
    border.width: root.chosen && !root.keyed ? 2 : 0
    border.color: PrSkin.mark

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: PrSkin.small
        spacing: PrSkin.small / 2
        LookArt { Layout.fillWidth: true; Layout.preferredHeight: width * 10 / 16; preset: root.preset }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: PrSkin.small / 2
            spacing: PrSkin.small
            PrText { Layout.fillWidth: true; text: root.preset.name; color: root.ink; Accessible.ignored: true }
            PrGlyph { visible: root.preset.pinned; name: "keep"; color: root.ink }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: PrSkin.small / 2
            PrGlyph { visible: root.worn; name: "check_circle"; color: root.ink }
            PrText {
                Layout.fillWidth: true
                role: "meta"
                color: root.chosen ? PrSkin.rowOnInk : PrSkin.muted
                Accessible.ignored: true
                text: root.worn ? Translation.tr("On now")
                    : [Files.familyLabel(root.preset.family), root.showFolder ? root.preset.folder : ""].filter(t => t !== "").join("  ·  ") || Translation.tr("Any shell family")
            }
        }
    }
    PrRing { shown: root.keyed; around: root.radius }
}
