import QtQuick
import qs.modules.common.widgets
import qs.modules.iris.style

// Text in the family's face. role: body, meta, title, mono, or label (the eyebrow above a group: small, muted, sentence case).
StyledText {
    property string role: "body"
    shouldUseNumberFont: false
    defaultFont: role === "title" ? InkSkin.titleFont : role === "mono" ? InkSkin.monoFont : InkSkin.mainFont
    font.pixelSize: role === "title" ? InkSkin.title : role === "meta" ? InkSkin.meta : role === "label" ? InkSkin.eyebrow : InkSkin.body
    font.weight: InkSkin.iris ? IrisStyle.weight(role === "title" || role === "label" ? Font.DemiBold : Font.Normal) : role === "title" || role === "label" ? Font.DemiBold : Font.Normal
    font.variableAxes: InkSkin.variableAxes
    color: role === "label" ? InkSkin.muted : InkSkin.text
    elide: Text.ElideRight
}
