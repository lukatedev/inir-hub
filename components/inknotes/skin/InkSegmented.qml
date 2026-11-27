pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.modules.iris.components

// A short choice (two or three options) shown whole: iRiS's segmented control, Material's selection array, and in
// Waffle a row of toggles on one plate. options: [{ value, label }]; picked(value) when one is chosen.
Loader {
    id: root
    property var options: []
    property var current
    property string hint: ""
    signal picked(var value)
    sourceComponent: InkSkin.iris ? irisChoice : InkSkin.waffle ? waffleChoice : materialChoice

    Component {
        id: irisChoice
        IrisSegmented {
            options: root.options
            current: root.current
            accessibleName: root.hint
            onPicked: value => root.picked(value)
        }
    }
    Component {
        id: materialChoice
        ConfigSelectionArray {
            enableSettingsSearch: false
            options: root.options.map(o => ({ displayName: o.label, value: o.value }))
            currentValue: root.current
            onSelected: value => root.picked(value)
        }
    }
    Component {
        id: waffleChoice
        InkGroup {
            Repeater {
                model: root.options
                InkButton {
                    required property var modelData
                    label: modelData.label
                    quiet: true
                    toggled: modelData.value === root.current
                    onClicked: root.picked(modelData.value)
                }
            }
        }
    }
}
