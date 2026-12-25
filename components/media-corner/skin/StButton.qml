pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string label: ""
    property string glyph: ""
    property string variant: "secondary" // "primary" | "brand" | "secondary" | "ghost" | "hero" | "danger"
    property bool compact: false
    property bool pill: StudioSkin.layoutMode !== "netflix"
    property bool active: false
    signal clicked()

    implicitHeight: root.compact ? Math.round(StudioSkin.controlH * 0.84) : StudioSkin.controlH
    implicitWidth: row.implicitWidth + (root.label.length > 0 ? Math.round(StudioSkin.gapMd * 1.7) : Math.round(StudioSkin.gapMd * 0.9))
    radius: root.pill ? StudioSkin.radiusPill : StudioSkin.radiusSm
    opacity: root.enabled ? 1.0 : 0.45

    color: {
        const hovered = mouse.containsMouse && root.enabled
        if (root.variant === "primary") return hovered ? Qt.darker(StudioSkin.accent, 1.08) : StudioSkin.accent
        if (root.variant === "brand") return hovered ? Qt.darker(StudioSkin.brand, 1.08) : StudioSkin.brand
        if (root.variant === "hero") return hovered ? Qt.lighter(StudioSkin.heroOverlay, 1.25) : StudioSkin.heroOverlay
        if (root.variant === "danger") return hovered ? Qt.darker(StudioSkin.danger, 1.1) : StudioSkin.danger
        if (root.variant === "ghost") return hovered || root.active ? StudioSkin.cardHover : "transparent"
        return hovered || root.active ? StudioSkin.cardHover : StudioSkin.card
    }
    border.width: (root.variant === "secondary" || (root.variant === "ghost" && root.active)) ? 1 : 0
    border.color: root.active ? StudioSkin.edgeStrong : StudioSkin.edge

    readonly property color inkColor: {
        if (root.variant === "primary") return StudioSkin.onAccent
        if (root.variant === "brand") return StudioSkin.onBrand
        if (root.variant === "hero" || root.variant === "danger") return StudioSkin.heroInk
        return StudioSkin.text
    }

    Behavior on color { ColorAnimation { duration: StudioSkin.animFast } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: StudioSkin.gapXs
        StIcon {
            visible: root.glyph.length > 0
            glyph: root.glyph
            size: Math.round((root.compact ? StudioSkin.fontMeta : StudioSkin.fontBody) * 1.3)
            color: root.inkColor
        }
        StText {
            visible: root.label.length > 0
            text: root.label
            role: root.compact ? "meta" : "body"
            font.weight: (root.variant === "primary" || root.variant === "brand") ? Font.DemiBold : Font.Medium
            color: root.inkColor
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.enabled) root.clicked()
    }
}
