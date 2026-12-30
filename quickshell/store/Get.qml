import QtQuick
import qs
import qs.parts
import qs.services

// The button of an app: get it, how far that is, or open it.
Rectangle {
    id: root
    property string name
    property var from: null                     // { kind, id, desk }
    property bool large: false
    property color on: Theme.upon               // on a card in another color: the button takes that of the letters
    property color under: "transparent"
    readonly property bool own: under.a > 0
    readonly property string key: from ? from.kind + ":" + from.id : ""
    readonly property var job: Store.jobs[key] ?? null
    readonly property bool here: from !== null && Store.has(from)
    width: job ? large ? 150 : 96 : Math.max(large ? 120 : 64, words.implicitWidth + (large ? 44 : 28))
    height: large ? 40 : 30
    radius: Theme.knob(height)
    color: own ? Qt.alpha(on, job ? 0.25 : hover.hovered ? 0.86 : 1) : job || here || !large ? hover.hovered && !job ? Qt.lighter(Theme.raised, 1.35) : Theme.raised : Theme.accent
    scale: press.pressed && !job ? 0.95 : 1
    clip: true
    Glide on width { time: 0.26 }
    Glide on scale { time: 0.14 }
    Behavior on color { ColorAnimation { duration: Theme.t(180) } }
    // It fills up from the left, in dots.
    DotBar { visible: root.job !== null; anchors.centerIn: parent; columns: root.large ? 18 : 11; rows: 2; pitch: 7; dot: 4; value: root.job?.part ?? 0; last: root.own ? root.on : Theme.second; color: root.own ? root.on : Theme.ink }
    Label { id: words; visible: !root.job; anchors.centerIn: parent; text: root.here ? "Open" : "Get"; size: root.large ? 14 : 13; strong: true; color: root.own ? root.under : root.here || !root.large ? Theme.ink : Theme.upon }
    HoverHandler { id: hover; cursorShape: root.job ? Qt.ArrowCursor : Qt.PointingHandCursor }
    TapHandler { id: press; enabled: root.job === null; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.here ? Store.start(root.from) : Store.add(root.name, root.from) }
}
