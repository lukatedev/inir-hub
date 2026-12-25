import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A slider over a range with its value and unit beside it. moved(value) on every step the person takes.
RowLayout {
    id: root
    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property string unit: ""
    property string label: ""
    signal moved(real value)
    spacing: PrSkin.small

    function shown(v: real): string {
        const digits = root.stepSize < 1 ? 2 : 0;
        return Number(v).toFixed(digits) + (root.unit === "" ? "" : (root.unit === "%" || root.unit === "×" ? "" : " ") + root.unit);
    }

    Slider {
        id: slider
        Accessible.name: root.label
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        Layout.fillWidth: true
        Layout.preferredWidth: PrSkin.body * 10
        from: root.from
        to: root.to
        stepSize: root.stepSize
        snapMode: Slider.SnapAlways
        value: root.value
        onMoved: root.moved(slider.value)
        background: Rectangle {
            x: slider.leftPadding
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: slider.availableWidth
            height: Math.round(PrSkin.small)
            radius: height / 2
            color: PrSkin.plate
            border.width: 1
            border.color: PrSkin.line
            Rectangle { width: slider.visualPosition * parent.width; height: parent.height; radius: parent.radius; color: PrSkin.accent }
        }
        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: Math.round(PrSkin.body * 1.2)
            height: width
            radius: width / 2
            color: PrSkin.accent
            border.width: 2
            border.color: PrSkin.sheet
            PrRing { shown: slider.activeFocus; around: parent.radius }
        }
    }
    PrText {
        Layout.preferredWidth: PrSkin.body * 4
        horizontalAlignment: Text.AlignRight
        text: root.shown(slider.value)
        role: "meta"
        color: PrSkin.muted
    }
}
