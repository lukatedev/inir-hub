import QtQuick
import qs.services
import "../ui"
import "../state"

// Who uses the Corner. Each person has a list, a history and tastes of their own.
Column {
    id: root
    spacing: Skin.px(30)

    property string editing: ""     // a profile id, or "new"
    property bool child: false
    function edit(p: var): void {
        root.editing = p ? p.id : "new"
        who.text = p ? p.name : ""
        root.child = p ? Boolean(p.isKids) : false
        aim.restart()
    }
    function save(): void {
        const name = who.text.trim()
        if (!name) return
        if (root.editing === "new") ProfileStore.addProfile(name, "person", "", root.child, "", "", [])
        else ProfileStore.updateProfile(root.editing, { name: name, isKids: root.child })
        root.editing = ""
    }
    Timer { id: aim; interval: 20; onTriggered: who.forceActiveFocus() }

    Column {
        width: parent.width
        spacing: Skin.px(4)
        Repeater {
            model: ProfileStore.profiles
            Item {
                id: row
                required property var modelData
                readonly property bool me: ProfileStore.activeProfile?.id === modelData.id
                width: root.width; height: Skin.px(72)
                Rectangle {
                    id: face
                    anchors.verticalCenter: parent.verticalCenter
                    width: Skin.px(48); height: width; radius: Skin.card
                    color: row.me ? Skin.screen : Skin.seatLit
                    Txt { anchors.centerIn: parent; role: "title"; size: 24; text: String(row.modelData.name).slice(0, 1).toUpperCase(); color: row.me ? Skin.room : Skin.screen }
                }
                Column {
                    anchors { left: face.right; leftMargin: Skin.px(16); verticalCenter: parent.verticalCenter }
                    Txt { role: "label"; size: 16; text: row.modelData.name }
                    Txt { visible: text.length > 0; role: "small"; color: Skin.aisle; text: [row.me ? Translation.tr("Watching now") : "", row.modelData.isKids ? Translation.tr("For children") : ""].filter(Boolean).join(", ") }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: Skin.px(6)
                    Btn { visible: !row.me; label: Translation.tr("Change to them"); onActivated: ProfileStore.selectProfile(row.modelData.id) }
                    IconBtn { plain: true; icon: "edit"; label: Translation.tr("Change name"); onActivated: root.edit(row.modelData) }
                    IconBtn { id: drop; property bool sure: false; visible: ProfileStore.profiles.length > 1; plain: !sure; icon: sure ? "delete_forever" : "delete"; label: sure ? Translation.tr("Press again: their list and history go too") : Translation.tr("Remove"); onActivated: { if (sure) gone.restart(); else { sure = true; calm.restart() } } }
                }
                Timer { id: calm; interval: 4000; onTriggered: drop.sure = false }
                Timer { id: gone; interval: 0; onTriggered: ProfileStore.deleteProfile(row.modelData.id) }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Skin.rule }
            }
        }
    }
    Btn { visible: !root.editing && ProfileStore.profiles.length < 10; icon: "person_add"; label: Translation.tr("Add a person"); onActivated: root.edit(null) }
    Column {
        visible: root.editing.length > 0
        width: Math.min(parent.width, Skin.px(460))
        spacing: Skin.px(12)
        Field { id: who; width: parent.width; label: Translation.tr("Name"); onAccepted: root.save() }
        Switch { width: parent.width; label: Translation.tr("For children"); detail: Translation.tr("Leaves out horror, crime, war and thrillers."); on: root.child; onActivated: root.child = !root.child }
        Row {
            spacing: Skin.px(8)
            Btn { main: true; label: Translation.tr("Save"); enabled: who.text.trim().length > 0; onActivated: root.save() }
            Btn { bare: true; label: Translation.tr("Leave it"); onActivated: root.editing = "" }
        }
    }
    Switch { visible: ProfileStore.profiles.length > 1; width: parent.width; label: Translation.tr("Ask who is watching when it opens"); on: Corner.options.askProfile; onActivated: Corner.set("askProfile", !Corner.options.askProfile) }
}
