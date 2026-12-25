pragma ComponentBehavior: Bound
import QtQuick

Text {
    id: root
    property string role: "body" // "micro" | "meta" | "body" | "subhead" | "heading" | "display" | "hero"
    color: StudioSkin.text
    font.family: (role === "heading" || role === "display" || role === "hero") ? StudioSkin.fontTitle : StudioSkin.fontMain
    font.pixelSize: role === "micro" ? StudioSkin.fontMicro
        : role === "meta" ? StudioSkin.fontMeta
        : role === "subhead" ? StudioSkin.fontSubhead
        : role === "heading" ? StudioSkin.fontHeading
        : role === "display" ? StudioSkin.fontDisplay
        : role === "hero" ? StudioSkin.fontHero
        : StudioSkin.fontBody
    font.weight: (role === "hero" || role === "display") ? Font.Bold
        : role === "heading" ? Font.DemiBold
        : role === "subhead" ? Font.Medium
        : Font.Normal
    renderType: Text.NativeRendering
    textFormat: Text.PlainText
}
