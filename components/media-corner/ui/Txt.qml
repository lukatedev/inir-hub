import QtQuick

Text {
    property string role: "body"
    property real size: Skin.sizes[role]

    font.family: Skin.face
    font.pixelSize: Skin.px(size)
    font.variableAxes: Skin.axes[role]
    color: Skin.screen
    textFormat: Text.PlainText
    wrapMode: Text.NoWrap
    elide: Text.ElideRight
    lineHeight: role === "display" || role === "title" ? 0.92 : role === "body" ? 1.3 : 1
}
