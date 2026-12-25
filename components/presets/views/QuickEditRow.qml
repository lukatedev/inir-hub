pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import "../skin"
import "../logic/QuickCatalog.js" as Catalog

// One setting of a preset as a Settings row: its name, a short hint, and the control its kind calls for.
// row: a row of QuickCatalog.build with label and hint already translated; edit: its change, if any.
Item {
    id: root
    required property var row
    property var edit: undefined
    signal edited(var value, bool valid, string raw)
    signal removeRequested()
    signal revertRequested()

    readonly property bool removed: root.edit !== undefined && root.edit.removed === true
    readonly property bool changed: root.edit !== undefined
    readonly property bool invalid: root.edit !== undefined && !root.removed && root.edit.valid === false
    readonly property var value: root.edit !== undefined && !root.removed && root.edit.valid ? root.edit.value : root.row.value
    readonly property string raw: root.edit !== undefined && !root.removed ? root.edit.raw : String(root.row.value)
    readonly property bool isDefault: !root.row.held && root.edit === undefined
    implicitHeight: line.implicitHeight + PrSkin.gap

    function take(value: var, raw: string): void {
        const checked = Catalog.accept(root.row, value);
        root.edited(checked.value, checked.ok, raw);
    }
    function problem(): string {
        if (root.row.kind === "colour") return Translation.tr("Enter a colour like #3366ff.");
        if (root.row.kind === "range" || root.row.kind === "number") return Translation.tr("Enter a number.");
        return Translation.tr("This value cannot be used.");
    }

    RowLayout {
        id: line
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: PrSkin.gap
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: PrSkin.body * 14
            spacing: 0
            opacity: root.removed ? 0.5 : 1
            RowLayout {
                id: title
                Layout.fillWidth: true
                spacing: PrSkin.small
                PrText { Layout.maximumWidth: title.width - tags.implicitWidth - PrSkin.small; text: root.row.label; font.strikeout: root.removed; wrapMode: Text.Wrap; elide: Text.ElideNone }
                Row {
                    id: tags
                    spacing: PrSkin.small / 2
                    Layout.alignment: Qt.AlignVCenter
                    Chip { visible: root.row.family !== ""; text: root.row.family }
                    Chip { visible: root.isDefault; text: Translation.tr("Default") }
                }
                Item { Layout.fillWidth: true }
            }
            PrText {
                visible: text !== ""
                Layout.fillWidth: true
                role: "meta"
                color: root.invalid ? PrSkin.danger : PrSkin.muted
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                text: root.removed ? Translation.tr("Applying leaves it as you have it.") : root.invalid ? root.problem() : root.row.hint
            }
        }
        Loader {
            id: control
            enabled: !root.removed
            Layout.alignment: Qt.AlignVCenter
            sourceComponent: ({ switch: switchControl, range: rangeControl, number: numberControl, choice: root.row.options.length <= 4 ? segmentedControl : selectControl,
                colour: colourControl, font: fontControl, text: textControl })[root.row.kind] ?? listControl
        }
        // Both always take their place, so the controls of every row line up.
        PrButton { opacity: root.changed ? 1 : 0; enabled: root.changed; symbol: "undo"; quiet: true; hint: Translation.tr("Revert"); name: hint + ", " + root.row.label; onClicked: root.revertRequested() }
        PrButton { opacity: root.row.held && !root.removed ? 1 : 0; enabled: root.row.held && !root.removed; symbol: "delete"; quiet: true; danger: true; hint: Translation.tr("Remove"); name: hint + ", " + root.row.label; onClicked: root.removeRequested() }
    }

    Component { id: switchControl; PrSwitch { label: root.row.label; checked: root.value === true; onToggled: on => root.take(on, String(on)) } }
    Component {
        id: rangeControl
        PrSlider {
            label: root.row.label
            implicitWidth: PrSkin.body * 16
            value: Number(root.value); from: root.row.min; to: root.row.max; stepSize: root.row.step; unit: root.row.unit
            onMoved: v => root.take(v, String(v))
        }
    }
    Component {
        id: numberControl
        PrStepper {
            label: root.row.label
            text: root.raw; unit: root.row.unit; stepSize: root.row.step ?? 1
            from: root.row.min ?? -Infinity; to: root.row.max ?? Infinity
            onEdited: t => root.take(t, t)
        }
    }
    Component { id: segmentedControl; PrSegmented { label: root.row.label; options: root.row.options.map(o => ({ value: o.value, label: Translation.tr(o.label) })); current: root.value; onPicked: v => root.take(v, String(v)) } }
    Component {
        id: selectControl
        PrSelect {
            title: root.row.label
            options: root.row.options.map(o => ({ value: o.value, label: Translation.tr(o.label) }))
            current: root.value; fallback: String(root.value)
            onPicked: v => root.take(v, String(v))
        }
    }
    Component { id: colourControl; PrSwatch { label: root.row.label; text: root.raw; valid: !root.invalid; placeholder: root.row.emptyOk ? Translation.tr("None") : ""; onEdited: t => root.take(t, t) } }
    Component { id: fontControl; PrFontField { label: root.row.label; text: root.raw; onEdited: t => root.take(t, t) } }
    Component { id: textControl; PrField { label: root.row.label; implicitWidth: PrSkin.body * 14; text: root.raw; onTextChanged: if (text !== root.raw) root.take(text, text) } }
    Component {
        id: listControl
        PrText {
            role: "meta"; color: PrSkin.muted
            text: root.row.count === 1 ? Translation.tr("1 item") : root.row.count >= 0 ? Translation.tr("%1 items").arg(root.row.count) : Translation.tr("Not set")
        }
    }
}
