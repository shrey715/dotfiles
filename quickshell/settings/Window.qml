pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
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
        "Displays": [Icons.screen, monitors], "Brightness": [Icons.sun, bright], "Sound": [Icons.sound, sound], "Mouse & touchpad": [Icons.arrow, pointer], "Keyboard": [Icons.keyboard, keyboard], "Gestures": [Icons.hand, gestures], "Modes": [Icons.sliders, modes], "Window rules": [Icons.pin, rules], "Printers": [Icons.printer, printers],
        "Network": [Icons.wifi, network], "Bluetooth": [Icons.bluetooth, bluetooth], "Phone": [Icons.phone, phone],
        "Presets": [Icons.sliders, presets], "Personalization": [Icons.picture, look], "Colors": [Icons.drop, colors], "Shape": [Icons.corner, shape], "Widgets": [Icons.grid, widgets], "Windows": [Icons.window, windows], "Title bars": [Icons.even, titles], "Top bar": [Icons.window, topbar], "Animations": [Icons.next, movement], "Workspaces": [Icons.grid, spaces], "Fonts": [Icons.letter, texts], "Night light": [Icons.warm, evening],
        "Notifications": [Icons.bell, notices], "Hot corners": [Icons.corner, corners], "Shortcuts": [Icons.keyboard, shortcuts], "Dock": [Icons.dock, dock], "Default apps": [Icons.grid, defaults], "Startup & session": [Icons.leave, startup], "Encrypted folders": [Icons.lock, vaulted], "Firewall": [Icons.wall, firewall], "Files and privacy": [Icons.folder, privacy], "Weather": [Icons.partly, weather], "Calendars": [Icons.page, calendars],
        "Power": [Icons.bolt, power], "Screen time": [Icons.hourglass, usage], "Region & language": [Icons.globe, region], "Accessibility": [Icons.access, access], "Backup": [Icons.box, backup], "Account": [Icons.person, you], "About": [Icons.info, about]
    })
    readonly property var parts: Prefs.parts.map(p => ({ name: p.name, group: p.group, words: p.words, keys: p.keys, icon: looks[p.name][0], view: looks[p.name][1] }))
    readonly property var found: {
        const words = search.text.trim().toLowerCase();
        if (!words) return parts;
        // From the start of a word, so "top" isn't all of the desktop. Only when there is nothing, from anywhere.
        const all = p => (" " + p.name + " " + p.group + " " + p.words + " " + Rows.words(p.name)).toLowerCase(), good = parts.filter(p => all(p).includes(" " + words));
        return good.length ? good : parts.filter(p => all(p).includes(words));
    }
    Component { id: monitors; Monitors {} }
    Component { id: bright; Panel { BrightPanel {} } }
    Component { id: sound; SoundPage {} }
    Component { id: pointer; Pointer {} }
    Component { id: gestures; Gestures {} }
    Component { id: modes; ModesPage {} }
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
    Component { id: shape; ShapePage {} }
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

    // A page, and the setting on it that was searched for: it comes into view and lights up.
    Component.onCompleted: Rows.load()
    function walk(by: int): void { const to = found[found.findIndex(p => p.name === Prefs.part) + by]; if (!to) return; go(to.name); list.itemAt(parts.findIndex(p => p.name === to.name)).key.forceActiveFocus(Qt.TabFocusReason); }
    function go(name: string): void { Prefs.row = Rows.first(name, search.text); Prefs.part = name; seek.restart(); }
    function hunt(among: Item, group: string, want: var): Item {
        for (const c of among.children) {
            if (!c.visible) continue;
            const mine = c.title || group;
            if (c.name === want.name && (!want.group || want.group === mine) || c.title === want.name) return c;
            const found = hunt(c, mine, want);
            if (found) return found;
        }
        return null;
    }
    Connections { target: Prefs; function onRowChanged(): void { if (Prefs.row) seek.restart(); } }
    Timer {
        id: seek
        interval: 80
        onTriggered: {
            const want = Prefs.row;
            Prefs.row = null;
            if (!want || !page.item || want.part !== root.parts[root.at].name) return;
            const item = root.hunt(page.item, "", want) ?? root.hunt(page.item, "", { name: want.name });
            if (!item) return;
            const top = item.mapToItem(view.contentItem, 0, 0).y;
            slip.to = Math.max(0, Math.min(view.contentHeight - view.height, top - view.height * 0.35));
            slip.restart();
            lit.parent = item;
            blink.restart();
        }
    }
    NumberAnimation { id: slip; target: view; property: "contentY"; duration: Theme.t(420); easing.type: Easing.OutQuint }
    Rectangle {
        id: lit
        z: -1
        width: parent?.width ?? 0
        height: Math.min(parent?.height ?? 0, 46)
        radius: Theme.row(14)
        color: Qt.alpha(Theme.ink, 0.08)
        border { width: 1.5; color: Theme.second }
        opacity: 0
        visible: opacity > 0
        SequentialAnimation { id: blink; NumberAnimation { target: lit; property: "opacity"; to: 1; duration: Theme.t(220) } PauseAnimation { duration: 1100 } NumberAnimation { target: lit; property: "opacity"; to: 0; duration: Theme.t(500) } }
    }

    readonly property int at: Math.max(0, parts.findIndex(p => p.name === Prefs.part))
    function step(by: int): void { Prefs.part = parts[(at + by + parts.length) % parts.length].name; }
    Shortcut { sequence: "Escape"; onActivated: Prefs.shown = false }
    Shortcut { sequences: ["Ctrl+Tab", "Ctrl+PgDown"]; onActivated: root.step(1) }
    Shortcut { sequences: ["Ctrl+Shift+Tab", "Ctrl+PgUp"]; onActivated: root.step(-1) }

    Item {
        width: 224
        height: parent.height
        Field { id: search; x: 14; y: 18; width: parent.width - 28; placeholderText: "Search"; onAccepted: if (root.found[0]) root.go(root.found[0].name) }
        // Every page has its row, and a search only hides some. Rows that come and go while the list scrolls end up on
        // top of each other in a ListView.
        Flickable {
            id: nav
            Free { view: nav }
            x: 14
            y: 68
            width: parent.width - 28
            height: parent.height - y
            clip: true
            rebound: Settle {}
            contentHeight: rows.height
            onContentHeightChanged: returnToBounds()
            function reveal(item: Item): void { if (item?.visible) positionViewAtChild(item, Flickable.Contain, Qt.point(0, 0)); }
            // The mark of the page you are on glides to the next one.
            Rectangle {
                readonly property Item it: list.count > root.at && root.found.some(p => p.name === Prefs.part) ? list.itemAt(root.at) : null
                y: it ? it.y + (it.first ? 33 : 0) : 0
                width: nav.width
                height: 34
                radius: Theme.row(14)
                color: Theme.raised
                opacity: it?.visible ? 1 : 0
                Glide on y { time: 0.26 }
                Fade on opacity {}
            }
            Column {
                id: rows
                width: parent.width
                Repeater {
                    id: list
                    model: root.parts
                    Item {
                        id: tab
                        readonly property alias key: hover
                        required property var modelData
                        required property int index
                        readonly property int place: root.found.findIndex(p => p.name === modelData.name)   // -1 while it isn't found
                        readonly property bool on: modelData.name === Prefs.part
                        readonly property bool first: place === 0 || root.found[place - 1]?.group !== modelData.group
                        visible: place >= 0
                        onOnChanged: if (on) Qt.callLater(nav.reveal, tab)
                        Component.onCompleted: if (on) Qt.callLater(nav.reveal, tab)
                        width: nav.width
                        height: (first ? 68 : 35) + (index === root.parts.length - 1 ? 14 : 0)
                        Label { visible: tab.first; x: 12; y: 12; text: tab.modelData.group; size: 12; color: Theme.soft }
                        Item {
                            y: tab.first ? 33 : 0
                            width: parent.width
                            height: 34
                            Rectangle { anchors.fill: parent; radius: Theme.row(14); color: Theme.raised; opacity: hover.hovered && !tab.on ? 0.7 : 0; Fade on opacity {} }
                            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; path: tab.modelData.icon; size: 17; lit: tab.on; color: tab.on ? Theme.ink : Theme.soft }
                            Label { id: name; x: 40; anchors.verticalCenter: parent.verticalCenter; text: tab.modelData.name; strong: tab.on }
                            Rectangle { visible: Prefs.changed(tab.modelData.keys); anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: 5; height: 5; radius: 2.5; color: Theme.soft }
                            Press { id: hover; walk: root.walk; focusPolicy: tab.on || activeFocus ? Qt.TabFocus : Qt.NoFocus; round: Theme.row(14); text: tab.modelData.name; onClicked: root.go(tab.modelData.name) }
                        }
                    }
                }
            }
        }
    }

    Flickable {
        id: view
        Free { view: view; onLiveChanged: if (live) slip.stop() }
        T.ScrollBar.vertical: Rail {}
        x: 224
        width: parent.width - x
        height: parent.height
        contentHeight: page.y + (page.item?.height ?? 0) + (reset.visible ? 64 : 26)
        clip: true
        rebound: Settle {}
        Title { x: 32; y: 24; width: page.width; text: root.parts[root.at].name; size: 30; opacity: page.opacity; transform: Translate { x: page.off * 0.5 } }
        Loader {
            id: page
            property real off: 0
            property int way: 1                 // where the next page comes from
            property int was: 0
            x: 32
            y: 80 + off
            width: Math.min(760, parent.width - 72)
            active: root.visible
            sourceComponent: root.parts[root.at].view
            onLoaded: { way = root.at < was ? -1 : 1; was = root.at; item.width = Qt.binding(() => page.width); slip.stop(); view.cancelFlick(); view.contentY = 0; arrive.restart(); if (Prefs.row) seek.restart(); }
            onSourceComponentChanged: { blink.stop(); lit.opacity = 0; lit.parent = nav; }
            ParallelAnimation {
                id: arrive
                NumberAnimation { target: page; property: "off"; from: 34 * page.way; to: 0; duration: Theme.t(420); easing.type: Easing.OutQuint }
                NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: Theme.t(260); easing.type: Easing.OutQuad }
            }
        }
        Pick {
            id: reset
            readonly property var keys: root.parts[root.at].keys ?? []
            visible: root.parts[root.at].name !== "Backup" && Prefs.changed(keys)
            x: 32
            y: page.y + (page.item?.height ?? 0) + 16
            text: "Reset to defaults"
            icon.name: Icons.again
            onClicked: Prefs.reset(keys)
        }
    }
}
