import QtQuick
import QtQuick.Layouts
import qs.services

// A number typed in a field, with minus and plus buttons. text is what the field shows; edited(text) for every change
// the person makes (the caller checks it and hands the text back).
RowLayout {
    id: root
    property string text: ""
    property string label: ""
    property real stepSize: 1
    property real from: -Infinity
    property real to: Infinity
    property string unit: ""
    signal edited(string text)
    spacing: PrSkin.small / 2

    function step(by: real): void {
        const now = Number(field.text);
        const base = field.text.trim() !== "" && isFinite(now) ? now : 0;
        field.text = String(Math.min(root.to, Math.max(root.from, Math.round((base + by) * 1000) / 1000)));
    }
    onTextChanged: if (field.text !== root.text) field.text = root.text
    Component.onCompleted: field.text = root.text

    PrButton { symbol: "remove"; quiet: true; hint: Translation.tr("Less"); name: hint + ", " + root.label; onClicked: root.step(-root.stepSize) }
    PrField {
        id: field
        label: root.label
        Layout.preferredWidth: PrSkin.body * 5
        onTextChanged: if (field.text !== root.text) root.edited(field.text)
    }
    PrButton { symbol: "add"; quiet: true; hint: Translation.tr("More"); name: hint + ", " + root.label; onClicked: root.step(root.stepSize) }
    PrText { visible: root.unit !== ""; text: root.unit; role: "meta"; color: PrSkin.muted }
}
