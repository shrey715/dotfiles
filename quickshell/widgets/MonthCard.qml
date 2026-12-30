pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

Rectangle {
    id: root

    property color ground: Theme.card
    property color ink: Theme.ink
    property color accent: Theme.accent
    property int away: 0
    onFirstChanged: Agenda.month = first
    Component.onCompleted: { Agenda.month = first; Agenda.chosen = Agenda.iso(clock.date); }

    readonly property date first: new Date(clock.date.getFullYear(), clock.date.getMonth() + away, 1)
    readonly property int starts: Prefs.now.weekStart < 0 ? Qt.locale().firstDayOfWeek % 7 : Prefs.now.weekStart
    readonly property int lead: (first.getDay() - starts + 7) % 7
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property int weeks: Math.ceil((lead + days) / 7)

    implicitWidth: Theme.panel
    implicitHeight: 92 + weeks * 34 + 12
    radius: Theme.round
    color: ground

    Glide on implicitHeight {}

    SystemClock { id: clock; precision: SystemClock.Hours }

    WheelHandler {
        property real turned: 0
        onWheel: event => {
            turned += event.angleDelta.y;
            if (Math.abs(turned) < 120) return;
            root.away += turned > 0 ? -1 : 1;
            turned = 0;
        }
    }

    Dots {
        x: 26
        y: 22
        text: root.first.toLocaleDateString(Qt.locale(), "MMM")
        pitch: 4
        dot: 3
        unlit: 0
        TapHandler { onTapped: root.away = 0 }
    }
    Text {
        anchors { right: parent.right; rightMargin: 26 }
        y: 26
        text: root.first.getFullYear()
        color: Qt.alpha(root.ink, 0.72)
        font { family: Theme.font; pixelSize: 15; features: ({ tnum: 1 }) }
    }

    Row {
        x: 16
        y: 62

        Repeater {
            model: 7

            Text {
                required property int index
                width: (Theme.panel - 32) / 7
                horizontalAlignment: Text.AlignHCenter
                text: Qt.locale().dayName((index + root.starts) % 7, Locale.ShortFormat).slice(0, 2)
                color: Qt.alpha(root.ink, 0.72)
                font { family: Theme.font; pixelSize: 13 }
            }
        }
    }

    property int from: 0
    onAwayChanged: { slide.dir = away > from ? 1 : -1; from = away; slide.restart(); }
    ParallelAnimation {
        id: slide
        property int dir: 1
        NumberAnimation { target: grid; property: "x"; from: 16 + slide.dir * 36; to: 16; duration: Theme.t(280); easing.type: Easing.OutCubic }
        NumberAnimation { target: grid; property: "opacity"; from: 0; to: 1; duration: Theme.t(240) }
    }

    Grid {
        id: grid
        x: 16
        y: 88
        columns: 7

        Repeater {
            model: root.weeks * 7

            Item {
                id: cell
                required property int index
                readonly property int day: index - root.lead + 1
                readonly property bool inside: day >= 1 && day <= root.days
                readonly property bool today: root.away === 0 && day === clock.date.getDate()
                readonly property string date: inside ? Agenda.iso(new Date(root.first.getFullYear(), root.first.getMonth(), day)) : ""
                readonly property bool busy: inside && (Agenda.days[date]?.length ?? 0) > 0
                readonly property bool picked: inside && Agenda.chosen === date
                readonly property bool weekend: [0, 6].includes((index + root.starts) % 7)

                width: (Theme.panel - 32) / 7
                height: 34

                Rectangle {
                    anchors.centerIn: parent
                    width: 32
                    height: 32
                    radius: Theme.knob(28)
                    visible: cell.inside && (cell.today || hover.hovered || cell.picked)
                    border { width: cell.picked && !cell.today ? 1.5 : 0; color: root.ink }
                    color: cell.today ? Theme.second : Qt.alpha(root.ink, hover.hovered ? 0.12 : 0)
                }
                Text {
                    anchors.centerIn: parent
                    visible: cell.inside
                    text: cell.day
                    color: cell.today ? root.ink : Qt.alpha(root.ink, cell.weekend ? 0.7 : 1)
                    font { family: Theme.font; pixelSize: 14; weight: cell.today ? Font.DemiBold : Font.Normal; features: ({ tnum: 1 }) }
                }
                Rectangle { visible: cell.busy; anchors.horizontalCenter: parent.horizontalCenter; y: 28; width: 4; height: 4; radius: 2; color: cell.today ? root.ink : Theme.second }
                HoverHandler { id: hover; enabled: cell.inside; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: cell.inside; onTapped: Agenda.chosen = cell.date }
            }
        }
    }
}
