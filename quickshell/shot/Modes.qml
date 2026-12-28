import QtQuick
import qs
import qs.parts
import qs.services

// The bar under a frozen screen: picture or video, of what, and how.
Rectangle {
    id: root
    width: row.width + 20
    height: 60
    radius: Theme.r(30)
    color: Theme.ground
    border { width: 1; color: Theme.raised }
    MouseArea { anchors.fill: parent }

    component Choices: Rectangle {
        id: set
        property var list: []               // [value, words, icon]
        property var value
        signal chose(what: var)
        anchors.verticalCenter: parent.verticalCenter
        width: inner.width + 6
        height: 40
        radius: Theme.r(20)
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Row {
            id: inner
            x: 3; y: 3
            Repeater {
                model: set.list
                Rectangle {
                    id: one
                    required property var modelData
                    readonly property bool on: set.value === modelData[0]
                    width: (modelData[2] ? 38 : 0) + (modelData[1] ? words.implicitWidth + (modelData[2] ? 8 : 26) : 0)
                    height: 34
                    radius: Theme.r(17)
                    color: on ? Theme.accent : over.hovered ? Theme.raised : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Icon { visible: !!one.modelData[2]; x: 11; anchors.verticalCenter: parent.verticalCenter; path: one.modelData[2] ?? ""; size: 16; color: one.on ? Theme.ground : Theme.ink }
                    Label { id: words; x: one.modelData[2] ? 34 : 13; anchors.verticalCenter: parent.verticalCenter; text: one.modelData[1]; size: 13; strong: true; color: one.on ? Theme.ground : Theme.ink }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: set.chose(one.modelData[0]) }
                }
            }
        }
    }
    Row {
        id: row
        x: 10
        height: parent.height
        spacing: 8
        Choices { list: [[false, "", Icons.picture], [true, "", Icons.film]]; value: Shot.video; onChose: v => Shot.video = v }
        Choices { list: [["area", "Area"], ["window", "Window"], ["screen", "Screen"]]; value: Shot.what; onChose: v => Shot.what = v }
        Choices { visible: !Shot.video; list: [[0, "Now", Icons.hourglass], [3, "3 s"], [10, "10 s"]]; value: Shot.options.timer; onChose: v => Shot.set("timer", v) }
        Choices { visible: Shot.video; list: [["none", "No sound"], ["system", "System"], ["mic", "Mic"]]; value: Shot.options.sound; onChose: v => Shot.set("sound", v) }
        Choices { visible: Shot.video; list: [[30, "30 fps"], [60, "60 fps"]]; value: Shot.options.rate; onChose: v => Shot.set("rate", v) }
        Button { anchors.verticalCenter: parent.verticalCenter; size: 40; icon: Icons.close; filled: true; onTapped: Shot.cancel() }
    }
}
