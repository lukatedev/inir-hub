pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: root
    property string text: ""
    property string tone: "neutral" // "neutral" | "match" | "live" | "brand" | "warn"

    implicitHeight: Math.round(StudioSkin.fontMicro * 1.85)
    implicitWidth: label.implicitWidth + StudioSkin.gapSm * 1.4
    radius: StudioSkin.radiusSm
    color: root.tone === "live" ? StudioSkin.danger
        : root.tone === "brand" ? StudioSkin.brand
        : root.tone === "match" ? StudioSkin.surface
        : root.tone === "warn" ? StudioSkin.surface
        : StudioSkin.surface
    border.width: (root.tone === "live" || root.tone === "brand") ? 0 : 1
    border.color: root.tone === "match" ? StudioSkin.success
        : root.tone === "warn" ? StudioSkin.warning
        : StudioSkin.edge

    StText {
        id: label
        anchors.centerIn: parent
        text: root.text
        role: "micro"
        font.weight: Font.DemiBold
        color: root.tone === "live" ? StudioSkin.heroInk
            : root.tone === "brand" ? StudioSkin.onBrand
            : root.tone === "match" ? StudioSkin.success
            : root.tone === "warn" ? StudioSkin.warning
            : StudioSkin.muted
    }
}
