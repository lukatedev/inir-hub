import QtQuick
import qs.services
import "../ui"
import "../state"

// Who is watching: each person keeps their own list, history and tastes.
FocusScope {
    id: root

    Rectangle { anchors.fill: parent; color: Skin.room }
    TapHandler { }

    Column {
        anchors.centerIn: parent
        spacing: Skin.px(44)
        Txt { anchors.horizontalCenter: parent.horizontalCenter; role: "display"; text: Translation.tr("Who is watching?") }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Skin.px(24)
            Repeater {
                model: ProfileStore.profiles
                Pressable {
                    id: face
                    required property var modelData
                    width: Skin.px(150); height: Skin.px(196)
                    radius: Skin.card
                    label: modelData.name
                    ring: false     // the whole face lights up
                    onActivated: leave.restart()
                    Timer { id: leave; interval: 0; onTriggered: { ProfileStore.selectProfile(face.modelData.id); Corner.go("home") } }
                    Item {
                        width: parent.width; height: width
                        scale: face.lit ? 1.05 : 1
                        Behavior on scale { NumberAnimation { duration: Skin.ms(220); easing.type: Easing.OutCubic } }
                        Rectangle { anchors.fill: parent; radius: Skin.card; color: face.lit ? Skin.screen : Skin.seatLit }
                        Txt { anchors.centerIn: parent; role: "display"; size: 96; text: face.label.slice(0, 1).toUpperCase(); color: face.lit ? Skin.room : Skin.screen }
                        Art { visible: source.length > 0; anchors.fill: parent; source: face.modelData.photoUrl ?? "" }
                    }
                    Txt { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: parent.width; horizontalAlignment: Text.AlignHCenter; role: "heading"; size: 18; text: face.label; color: face.lit ? Skin.screen : Skin.aisle }
                }
            }
        }
    }
}
