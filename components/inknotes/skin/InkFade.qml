import QtQuick

// A colour that changes with a state (hover, selection) eases at the family's feedback pace: `Behavior on color { InkFade {} }`.
ColorAnimation {
    duration: InkSkin.feedbackMs
    easing.type: InkSkin.feedbackEasing
    easing.bezierCurve: InkSkin.feedbackCurve
}
