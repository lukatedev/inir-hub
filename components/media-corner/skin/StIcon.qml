pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common.widgets

MaterialSymbol {
    id: root
    property string glyph: ""
    property int size: Math.round(StudioSkin.fontBody * 1.35)
    text: root.glyph
    iconSize: root.size
    color: StudioSkin.text
}
