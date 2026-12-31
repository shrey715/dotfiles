pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// What a file looks like: its small picture if there is one, a folder with what is in it looking out, or a sheet of paper.
Item {
    id: root
    property var f                              // { path, name, dir, size }
    property bool large: false                  // for icons: folders show pictures that are in them
    readonly property string end: f ? Files.end(f) : ""
    readonly property string file: f ? (Files.thumbs, Files.thumb(f, end, large)) : ""
    readonly property bool shown: shot.status === Image.Ready
    readonly property real unit: Math.min(width, height)

    Loader { anchors.fill: parent; active: !!root.f && !root.shown; sourceComponent: Prefs.now.iconStyle === "dots" ? dots : root.f?.dir ? folder : sheet }
    Image {
        id: shot
        anchors.fill: parent
        source: root.file
        sourceSize: Qt.size(root.large ? 256 : 88, root.large ? 256 : 88)
        fillMode: root.large ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        // Barely rounded, by covering its corners: cutting them would take a layer for each.
        Rectangle {
            visible: root.shown && Prefs.now.roundPictures > 0
            readonly property real r: Math.min(Theme.pic(root.large ? 16 : 11), shot.paintedHeight / 2)
            anchors.centerIn: parent
            width: shot.paintedWidth + 2 * border.width
            height: shot.paintedHeight + 2 * border.width
            radius: r + border.width
            color: "transparent"
            border { width: Math.ceil(r * 0.42) + 1; color: root.behind }
        }
    }
    property color behind: Theme.ground         // what this lies on

    // In dots, as all icons of this desktop (icons/make.py)
    Component {
        id: dots
        Item {
            id: board
            readonly property real side: Math.round(Math.min(parent.width, parent.height * (root.f?.dir ? 1.2 : 1)))
            Image { anchors.centerIn: parent; width: board.side; height: board.side; source: root.f ? Quickshell.iconPath(Files.dotted(root.f, root.end), "text-x-generic") : ""; sourceSize: Qt.size(board.side * 2, board.side * 2) }
        }
    }
    Component {
        id: folder
        Item {
            id: art
            readonly property real w: Math.min(parent.width, parent.height * 1.24)
            readonly property real h: w * 0.8
            readonly property color tone: Qt.tint(Theme.light ? Theme.mix(0.35) : Theme.mix(0.78), Qt.alpha(Theme.second, 0.46))
            readonly property var inside: root.large ? Files.peeks[root.f?.path] ?? [] : []
            Component.onCompleted: if (root.large && root.f) Files.peek(root.f.path)
            Item {
                anchors.centerIn: parent
                width: art.w; height: art.h
                Rectangle { width: parent.width * 0.44; height: parent.height * 0.4; radius: art.w * 0.07; color: Qt.darker(art.tone, 1.32) }
                Rectangle { y: parent.height * 0.11; width: parent.width; height: parent.height * 0.6; radius: art.w * 0.07; color: Qt.darker(art.tone, 1.32) }
                // Paper only when there is something in it
                Rectangle { visible: (root.f?.size ?? 0) > 0 && !art.inside.length; x: parent.width * 0.09; y: parent.height * 0.2; width: parent.width * 0.82; height: parent.height * 0.4; radius: 1; color: "#f3f2ee" }
                Repeater {
                    model: art.inside
                    Image {
                        required property string modelData
                        required property int index
                        x: art.w * (0.1 + index * 0.8 / art.inside.length)
                        y: art.h * (index % 2 ? 0.07 : 0.02)
                        width: art.w * 0.8 / art.inside.length - 2
                        height: art.h * 0.62
                        source: modelData
                        sourceSize: Qt.size(128, 128)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
                Rectangle { y: parent.height * 0.32; width: parent.width; height: parent.height * 0.68; radius: art.w * 0.07; color: art.tone }
            }
        }
    }
    Component {
        id: sheet
        Item {
            id: paper
            readonly property real h: Math.min(parent.height * (root.large ? 0.92 : 0.88), 130)
            readonly property real w: Math.round(h * 0.76)
            readonly property bool named: root.end !== "" && root.end.length <= 5
            Rectangle {
                anchors.centerIn: parent
                width: paper.w; height: paper.h
                radius: Math.max(1, Theme.pic(root.large ? 10 : 5))
                color: Theme.light ? "#ffffff" : "#eceae4"
                border { width: Theme.light ? 1 : 0; color: Theme.mix(0.25) }
                Icon { visible: !paper.named || root.large; anchors.horizontalCenter: parent.horizontalCenter; y: paper.named ? parent.height * 0.2 : (parent.height - height) / 2; size: paper.w * (paper.named ? 0.42 : 0.6); line: root.large ? 1.3 : 1.8; color: "#77756d"; path: root.f ? Files.icon(root.f, root.end) : "" }
                Text {
                    visible: paper.named
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Math.round(paper.h * (root.large ? 0.12 : 0.16)) }
                    width: parent.width - 2
                    horizontalAlignment: Text.AlignHCenter
                    text: root.end
                    textFormat: Text.PlainText
                    color: "#34332f"
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 6
                    font { family: Theme.font; pixelSize: root.large ? Math.round(paper.h * 0.17) : 9; weight: Font.DemiBold }
                }
            }
        }
    }
}
