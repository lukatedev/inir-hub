pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../state"

// Cinematic transition curtain when switching themes or layout styles so changes feel intentional and lush.
Item {
    id: root
    anchors.fill: parent
    z: 98
    visible: veilOpacity > 0.01

    property real veilOpacity: 0.0
    property string headline: ""
    property string subline: ""
    property var _pendingApply: null

    function trigger(titleText: string, subtitleText: string, applyFn: var): void {
        if (StudioSkin.reduceMotion) {
            if (applyFn) applyFn()
            return
        }
        root.headline = titleText
        root.subline = subtitleText
        root._pendingApply = applyFn
        seq.restart()
    }

    SequentialAnimation {
        id: seq
        NumberAnimation { target: root; property: "veilOpacity"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
        ScriptAction {
            script: {
                if (root._pendingApply) {
                    const fn = root._pendingApply
                    root._pendingApply = null
                    fn()
                }
            }
        }
        PauseAnimation { duration: 260 }
        NumberAnimation { target: root; property: "veilOpacity"; from: 1.0; to: 0.0; duration: 320; easing.type: Easing.InOutCubic }
    }

    Rectangle {
        anchors.fill: parent
        color: StudioSkin.canvas
        opacity: root.veilOpacity

        ColumnLayout {
            anchors.centerIn: parent
            spacing: StudioSkin.gapSm

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: Math.round(StudioSkin.unit * 3.6)
                height: width
                radius: StudioSkin.radiusMd
                color: StudioSkin.brand
                StIcon {
                    anchors.centerIn: parent
                    glyph: "auto_awesome"
                    size: Math.round(StudioSkin.unit * 1.9)
                    color: StudioSkin.onBrand
                }
            }

            StText {
                Layout.alignment: Qt.AlignHCenter
                text: root.headline
                role: "display"
            }

            StText {
                visible: root.subline.length > 0
                Layout.alignment: Qt.AlignHCenter
                text: root.subline
                role: "meta"
                color: StudioSkin.muted
            }
        }
    }
}
