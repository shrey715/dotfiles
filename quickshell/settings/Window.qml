pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.notches
import qs.parts
import qs.services
import qs.widgets

// Everything you can set, one part at a time.
FloatingWindow {
    id: root
    title: "Settings"
    visible: Prefs.shown
    implicitWidth: 980
    implicitHeight: 700
    color: Theme.ground
    onClosed: Prefs.shown = false

    readonly property var looks: ({
        "Displays": [Icons.screen, monitors], "Brightness": [Icons.sun, bright], "Sound": [Icons.sound, sound], "Mouse & touchpad": [Icons.arrow, pointer], "Keyboard": [Icons.keyboard, keyboard], "Gestures": [Icons.hand, gestures], "Window rules": [Icons.pin, rules], "Printers": [Icons.printer, printers],
        "Network": [Icons.wifi, network], "Bluetooth": [Icons.bluetooth, bluetooth], "Phone": [Icons.phone, phone],
        "Presets": [Icons.sliders, presets], "Personalization": [Icons.picture, look], "Colors": [Icons.drop, colors], "Widgets": [Icons.grid, widgets], "Windows": [Icons.window, windows], "Title bars": [Icons.even, titles], "Top bar": [Icons.window, topbar], "Animations": [Icons.next, movement], "Workspaces": [Icons.grid, spaces], "Fonts": [Icons.letter, texts], "Night light": [Icons.warm, evening],
        "Notifications": [Icons.bell, notices], "Hot corners": [Icons.corner, corners], "Shortcuts": [Icons.keyboard, shortcuts], "Dock": [Icons.dock, dock], "Default apps": [Icons.grid, defaults], "Startup & session": [Icons.leave, startup], "Encrypted folders": [Icons.lock, vaulted], "Firewall": [Icons.wall, firewall], "Files and privacy": [Icons.folder, privacy], "Weather": [Icons.partly, weather], "Calendars": [Icons.page, calendars],
        "Power": [Icons.bolt, power], "Screen time": [Icons.hourglass, usage], "Region & language": [Icons.globe, region], "Accessibility": [Icons.access, access], "Backup": [Icons.box, backup], "Account": [Icons.person, you], "About": [Icons.info, about]
    })
    readonly property var parts: Prefs.parts.map(p => ({ name: p.name, group: p.group, words: p.words, keys: p.keys, icon: looks[p.name][0], view: looks[p.name][1] }))
    readonly property var found: {
        const words = search.text.trim().toLowerCase();
        if (!words) return parts;
        // From the start of a word, so "top" isn't all of the desktop. Only when there is nothing, from anywhere.
        const all = p => (" " + p.name + " " + p.group + " " + p.words).toLowerCase(), good = parts.filter(p => all(p).includes(" " + words));
        return good.length ? good : parts.filter(p => all(p).includes(words));
    }
    Component { id: monitors; Monitors {} }
    Component { id: bright; Panel { BrightPanel {} } }
    Component { id: sound; SoundPage {} }
    Component { id: pointer; Pointer {} }
    Component { id: gestures; Gestures {} }
    Component { id: rules; Rules {} }
    Component { id: keyboard; Keyboard {} }
    Component { id: printers; Printers {} }
    Component { id: network; Panel { NetworkPanel {} } }
    Component { id: bluetooth; Panel { DeviceShelf {} } }
    Component { id: phone; Panel { PhonePanel {} } }
    Component { id: usage; TimePage {} }
    Component { id: widgets; WidgetsPage {} }
    Component { id: presets; PresetsPage {} }
    Component { id: look; Look {} }
    Component { id: colors; ColorsPage {} }
    Component { id: backup; Backup {} }
    Component { id: windows; WindowsPage {} }
    Component { id: titles; TitleBars {} }
    Component { id: topbar; TopBar {} }
    Component { id: movement; Movement {} }
    Component { id: spaces; Spaces {} }
    Component { id: texts; Texts {} }
    Component { id: evening; Evening {} }
    Component { id: notices; Notices {} }
    Component { id: corners; CornersPage {} }
    Component { id: shortcuts; KeysPage {} }
    Component { id: dock; DockPage {} }
    Component { id: defaults; Defaults {} }
    Component { id: startup; Startup {} }
    Component { id: weather; Place {} }
    Component { id: calendars; Calendars {} }
    Component { id: power; PowerPage {} }
    Component { id: privacy; Privacy {} }
    Component { id: vaulted; Vaulted {} }
    Component { id: firewall; Firewall {} }
    Component { id: region; RegionPage {} }
    Component { id: access; Access {} }
    Component { id: you; You {} }
    Component { id: about; About {} }

    readonly property int at: Math.max(0, parts.findIndex(p => p.name === Prefs.part))
    function step(by: int): void { Prefs.part = parts[(at + by + parts.length) % parts.length].name; }
    Shortcut { sequence: "Escape"; onActivated: Prefs.shown = false }
    Shortcut { sequences: ["Ctrl+Tab", "Ctrl+PgDown"]; onActivated: root.step(1) }
    Shortcut { sequences: ["Ctrl+Shift+Tab", "Ctrl+PgUp"]; onActivated: root.step(-1) }

    Item {
        width: 232
        height: parent.height
        Field { id: search; x: 16; y: 20; width: parent.width - 30; hint: "Search"; onAccepted: if (root.found[0]) Prefs.part = root.found[0].name }
        // Every page has its row, and a search only hides some. Rows that come and go while the list scrolls end up on
        // top of each other in a ListView.
        Flickable {
            id: nav
            x: 16
            y: 72
            width: parent.width - 30
            height: parent.height - y - 12
            clip: true
            rebound: Settle {}
            contentHeight: rows.height
            onContentHeightChanged: returnToBounds()
            function reveal(item: Item): void { if (item?.visible) contentY = Math.max(0, Math.min(contentHeight - height, Math.max(item.y + item.height - height, Math.min(item.y, contentY)))); }
            Column {
                id: rows
                width: parent.width
                Repeater {
                    model: root.parts
                    Item {
                        id: tab
                        required property var modelData
                        required property int index
                        readonly property int place: root.found.findIndex(p => p.name === modelData.name)   // -1 while it isn't found
                        readonly property bool on: modelData.name === Prefs.part
                        readonly property bool first: place === 0 || root.found[place - 1]?.group !== modelData.group
                        visible: place >= 0
                        onOnChanged: if (on) Qt.callLater(nav.reveal, tab)
                        Component.onCompleted: if (on) Qt.callLater(nav.reveal, tab)
                        width: nav.width
                        height: first ? 72 : 41
                        Label { visible: tab.first; x: 6; y: 10; text: tab.modelData.group; size: 12; color: Theme.soft }
                        Item {
                            y: parent.height - 41
                            width: parent.width
                            height: 40
                            Rectangle { anchors.fill: parent; radius: Theme.r(14); color: tab.on ? Theme.accent : Theme.raised; opacity: tab.on || hover.hovered ? 1 : 0; Fade on opacity {} Behavior on color { ColorAnimation { duration: Theme.t(160) } } }
                            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; path: tab.modelData.icon; size: 17; color: name.color }
                            Label { id: name; x: 42; anchors.verticalCenter: parent.verticalCenter; text: tab.modelData.name; strong: true; color: tab.on ? Theme.ground : Theme.ink; Behavior on color { ColorAnimation { duration: Theme.t(160) } } }
                            Rectangle { visible: Prefs.changed(tab.modelData.keys); anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } width: 6; height: 6; radius: 3; color: Theme.second }
                            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Prefs.part = tab.modelData.name }
                        }
                    }
                }
            }
        }
    }

    Flickable {
        id: view
        x: 232
        width: parent.width - x
        height: parent.height
        contentHeight: page.y + (page.item?.height ?? 0) + (reset.visible ? 64 : 26)
        clip: true
        rebound: Settle {}
        Title { x: 18; y: 22; width: page.width; text: root.parts[root.at].name; size: 30; opacity: page.opacity }
        Loader {
            id: page
            property real off: 0
            x: 14
            y: 78 + off
            width: parent.width - 40
            active: root.visible
            sourceComponent: root.parts[root.at].view
            onLoaded: { item.width = Qt.binding(() => page.width); view.contentY = 0; arrive.restart(); }
            ParallelAnimation {
                id: arrive
                NumberAnimation { target: page; property: "off"; from: 16; to: 0; duration: Theme.t(300); easing.type: Easing.OutCubic }
                NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: Theme.t(220) }
            }
        }
        Pick {
            id: reset
            readonly property var keys: root.parts[root.at].keys ?? []
            visible: root.parts[root.at].name !== "Backup" && Prefs.changed(keys)
            x: 14
            y: page.y + (page.item?.height ?? 0) + 16
            text: "Reset to defaults"
            icon: Icons.again
            onTapped: Prefs.reset(keys)
        }
        Rectangle { parent: view; visible: view.contentHeight > view.height + 1; anchors { right: parent.right; rightMargin: 6 } y: view.visibleArea.yPosition * view.height; width: 4; height: view.visibleArea.heightRatio * view.height; radius: 2; color: Theme.raised }
    }
}
