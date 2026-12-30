pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// The way to a folder, one part after the other. A click goes there, and files can be dropped on each.
Row {
    id: root
    property string place: ""
    property bool full: false
    property int most: 5
    signal chosen(path: string)
    signal another(path: string)
    signal dropped(urls: var, path: string)
    height: 36
    spacing: 2
    clip: true
    readonly property var parts: {
        if (place === "recent" || place === "trash" || !place) return [[place === "trash" ? "Trash" : "Recent", place]];
        const m = /^arc:(.*)\|(.*)$/.exec(place), path = m ? m[1] : place, home = path === Prefs.home || path.startsWith(Prefs.home + "/"), rest = (home ? path.slice(Prefs.home.length) : path).split("/").filter(Boolean);
        let at = home ? Prefs.home : "";
        const all = [[home ? "Home" : "System", home ? Prefs.home : "/"], ...rest.map(p => [p, at += "/" + p])];
        if (m) { all[all.length - 1] = [all[all.length - 1][0], "arc:" + path + "|"]; let inner = ""; for (const p of m[2].split("/").filter(Boolean)) all.push([p, "arc:" + path + "|" + (inner += (inner ? "/" : "") + p)]); }
        return all.length > most ? [all[0], ["…", all[all.length - most + 1][1]], ...all.slice(2 - most)] : all;
    }
    Repeater {
        model: root.parts
        Row {
            id: part
            required property var modelData
            required property int index
            height: 34
            Icon { visible: part.index > 0; anchors.verticalCenter: parent.verticalCenter; path: Icons.more; size: 12; color: Theme.soft }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(260, bit.implicitWidth) + 16
                height: 30
                radius: Theme.row(10)
                color: crumb.hovered || into.containsDrag ? Theme.raised : "transparent"
                border { width: into.containsDrag ? 1.5 : 0; color: Theme.second }
                Label { id: bit; x: 8; width: Math.min(260, implicitWidth); anchors.verticalCenter: parent.verticalCenter; value: false; text: part.modelData[0]; size: part.index === root.parts.length - 1 ? 19 : 13; strong: part.index === root.parts.length - 1; color: part.index === root.parts.length - 1 ? Theme.ink : Theme.soft }
                HoverHandler { id: crumb; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.chosen(part.modelData[1]) }
                TapHandler { enabled: root.full; acceptedButtons: Qt.MiddleButton; onTapped: root.another(part.modelData[1]) }
                DropArea { id: into; anchors.fill: parent; enabled: root.full && part.modelData[1].startsWith("/"); keys: ["text/uri-list"]; onDropped: drop => { drop.accept(); root.dropped(drop.urls, part.modelData[1]); } }
            }
        }
    }
}
