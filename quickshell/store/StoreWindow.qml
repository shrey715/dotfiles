pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.files
import qs.parts
import qs.services

// The app store
FloatingWindow {
    id: root
    title: "App store"
    visible: Store.shown
    implicitWidth: 1080
    implicitHeight: 740
    minimumSize: Qt.size(760, 480)
    color: Theme.ground
    onClosed: Store.shown = false
    readonly property var parts: [{ id: "discover", name: "Discover", icon: Icons.search }, { id: "updates", name: "Updates", icon: Icons.fetch, count: Store.count }, { id: "installed", name: "Installed", icon: Icons.check }, { head: "Kinds" }, ...Store.kinds.map(k => ({ id: k[0], name: k[1], icon: k[2] }))]
    readonly property string at: Store.app ? "app:" + Store.app.name : Store.view

    Rectangle {
        id: side
        width: 224
        height: parent.height
        color: Theme.card
        Field { id: search; x: 14; y: 18; width: parent.width - 28; hint: "Search apps"; input.onTextChanged: Store.words = text; Connections { target: Store; function onWordsChanged(): void { if (search.text !== Store.words) search.text = Store.words; } } Component.onCompleted: input.forceActiveFocus() }
        Item {
            x: 14; y: 72
            width: parent.width - 28
            height: parent.height - y
            Rectangle {
                readonly property Item it: { const i = root.parts.findIndex(p => p.id === Store.view); return rows.count > i && i >= 0 ? rows.itemAt(i) : null; }
                y: it?.y ?? 0
                width: parent.width
                height: 34
                radius: Theme.row(14)
                color: Theme.picked
                opacity: it ? 1 : 0
                Glide on y { time: 0.26 }
                Fade on opacity {}
            }
            Column {
                width: parent.width
                spacing: 1
                Repeater {
                    id: rows
                    model: root.parts.length
                    Item {
                        id: one
                        required property int index
                        readonly property var it: root.parts[index]
                        readonly property bool on: it.id === Store.view
                        width: parent.width
                        height: it.head ? 38 : 34
                        Label { visible: !!one.it.head; x: 12; anchors { bottom: parent.bottom; bottomMargin: 6 } text: one.it.head ?? ""; size: 12; color: Theme.soft }
                        Rectangle { visible: !one.it.head; anchors.fill: parent; radius: Theme.row(14); color: Theme.raised; opacity: over.hovered && !one.on ? 0.7 : 0; Fade on opacity {} }
                        Icon { visible: !one.it.head; x: 12; anchors.verticalCenter: parent.verticalCenter; path: one.it.icon ?? ""; size: 17; lit: one.on; color: one.on ? Theme.second : Theme.soft }
                        Label { visible: !one.it.head; x: 40; anchors.verticalCenter: parent.verticalCenter; text: one.it.name ?? ""; strong: one.on }
                        Label { visible: (one.it.count ?? 0) > 0; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: one.it.count ?? ""; size: 12; color: Theme.second; strong: true }
                        HoverHandler { id: over; enabled: !one.it.head; cursorShape: Qt.PointingHandCursor }
                        TapHandler { enabled: !one.it.head; onTapped: Store.go(one.it.id) }
                    }
                }
            }
        }
    }

    Flickable {
        id: view
        x: 224
        width: parent.width - x
        height: parent.height
        contentHeight: page.y + (page.item?.height ?? 0) + 40
        clip: true
        rebound: Settle {}
        property var kept: ({})                 // how far down each page was
        property string was: ""
        Button { id: back; x: 28; y: 24; size: 34; icon: Icons.back; opacity: Store.app ? 1 : 0; visible: opacity > 0; Fade on opacity {} onTapped: Store.app = null }
        Title { x: 32; y: 24; visible: Store.app === null; opacity: page.opacity; size: 30; text: Store.view === "find" ? "Results" : root.parts.find(p => p.id === Store.view)?.name ?? "" }
        Loader {
            id: page
            property real off: 0
            x: 32 + off * 40
            y: 80
            opacity: 1 - Math.abs(off)
            width: Math.min(980, view.width - 64)
            sourceComponent: Store.app ? one : Store.view === "discover" ? discover : Store.view === "updates" ? updates : Store.view === "installed" ? installed : list
            onLoaded: item.width = Qt.binding(() => width)
        }
        NumberAnimation { id: come; target: page; property: "off"; to: 0; duration: Theme.t(380); easing.type: Easing.OutQuint }
        Connections { target: root; function onAtChanged(): void { const deeper = root.at.startsWith("app:"); view.kept[view.was] = view.contentY; view.was = root.at; if (Theme.pace) { page.off = deeper ? 0.99 : view.was in view.kept ? -0.99 : 0.99; come.restart(); } view.contentY = deeper ? 0 : Store.view === "find" ? 0 : view.kept[root.at] ?? 0; } }
        Rectangle { parent: view; visible: view.contentHeight > view.height + 1; anchors { right: parent.right; rightMargin: 6 } y: view.visibleArea.yPosition * view.height; width: 4; height: view.visibleArea.heightRatio * view.height; radius: 2; color: Theme.raised }
    }

    Component { id: one; Page { it: Store.app } }
    Component { id: list; Column { spacing: 12; Pair { width: parent.width; apps: Store.list } Label { visible: Store.view === "find" && !Store.list.length; text: "No results"; color: Theme.soft } } }
    Component {
        id: discover
        Column {
            id: page_
            spacing: 34
            readonly property var fresh: Store.lists.discover ?? []
            readonly property var first: fresh[0] ?? null
            // The newest, large
            Item {
                visible: page_.first !== null
                width: parent.width
                height: 300
                Image { id: big; width: Math.min(parent.width * 0.62, 560); height: 300; source: page_.first?.shots[0] ?? ""; sourceSize.height: 700; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop; asynchronous: true; opacity: status === Image.Ready ? 1 : 0; Fade on opacity { come: 300 } TapHandler { onTapped: Store.show(page_.first) } HoverHandler { cursorShape: Qt.PointingHandCursor } }
                Column {
                    anchors { left: big.right; leftMargin: 26; right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Face { size: 64; icon: page_.first?.icon ?? ""; name: page_.first?.name ?? "" }
                    Label { width: parent.width; text: page_.first?.name ?? ""; size: 24; strong: true; value: false; wrapMode: Text.Wrap; maximumLineCount: 2 }
                    Label { width: parent.width; text: page_.first?.text ?? ""; color: Theme.soft; value: false; wrapMode: Text.Wrap; maximumLineCount: 4 }
                    Item { width: 1; height: 2 }
                    Get { large: true; name: page_.first?.name ?? ""; from: page_.first ? Store.here(page_.first) ?? page_.first.from[0] : null }
                }
            }
            component Some: Column { id: some; property string title; property string kind; property var apps: []; visible: apps.length > 0; width: parent.width; spacing: 8; Item { width: parent.width; height: 24; Label { text: some.title; size: 16; strong: true } Label { visible: some.kind !== ""; anchors.right: parent.right; text: "All"; size: 13; color: more.hovered ? Theme.ink : Theme.soft; HoverHandler { id: more; cursorShape: Qt.PointingHandCursor } TapHandler { onTapped: Store.go(some.kind) } } } Pair { width: parent.width; apps: some.apps } }
            Some { title: "Recently updated"; apps: page_.fresh.slice(1, 9) }
            Some { title: "Pictures"; kind: "pictures"; apps: (Store.lists.pictures ?? []).slice(0, 6) }
            Some { title: "Sound and video"; kind: "sound"; apps: (Store.lists.sound ?? []).slice(0, 6) }
            Some { title: "Development"; kind: "code"; apps: (Store.lists.code ?? []).slice(0, 6) }
        }
    }
    component Entry_: Item {
        id: entry
        property string icon
        property string name
        property string note
        property bool bad: false
        default property alias side: side_.data
        width: parent?.width ?? 0
        height: 60
        Face { anchors.verticalCenter: parent.verticalCenter; size: 38; icon: entry.icon; name: entry.name }
        Column { x: 54; width: parent.width - x - side_.width - 14; anchors.verticalCenter: parent.verticalCenter; spacing: 2; Label { width: parent.width; text: entry.name; strong: true; value: false } Label { width: parent.width; visible: text !== ""; text: entry.note; size: 12; value: false; color: entry.bad ? Theme.alert : Theme.soft } }
        Row { id: side_; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8 }
    }
    Component {
        id: updates
        Column {
            spacing: 34
            Column {
                width: parent.width
                spacing: 8
                Item {
                    width: parent.width
                    height: 34
                    Label { anchors.verticalCenter: parent.verticalCenter; text: "System and apps"; size: 16; strong: true }
                    Pick { anchors { right: parent.right; verticalCenter: parent.verticalCenter } visible: Updates.count > 0 && !Updates.busy; main: true; text: "Update all"; onTapped: Updates.run(false) }
                }
                Label { visible: Updates.busy; width: parent.width; text: Updates.now ? "Installing " + Updates.now : Updates.text || "Preparing"; size: 13; color: Theme.soft }
                DotBar { visible: Updates.busy; columns: Math.floor(parent.width / pitch); rows: 2; value: Updates.part; last: Theme.second }
                Label { visible: !Updates.count && !Updates.busy; text: Updates.looking ? "Looking for updates" : "Everything is up to date"; color: Theme.soft }
                Repeater {
                    model: Updates.items.slice(0, 60)
                    Item { id: up; required property var modelData; width: parent.width; height: 32; Label { width: parent.width - 220; anchors.verticalCenter: parent.verticalCenter; text: up.modelData.name; value: false } Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 210; horizontalAlignment: Text.AlignRight; text: up.modelData.new ?? ""; size: 12; color: Theme.soft } }
                }
            }
            Column {
                width: parent.width
                visible: Store.have.images.length > 0
                spacing: 4
                Label { text: "AppImages"; size: 16; strong: true; bottomPadding: 6 }
                Repeater {
                    model: Store.have.images
                    Entry_ {
                        id: im
                        required property var modelData
                        readonly property var news: Store.newer.find(n => n.file === modelData.file) ?? null
                        readonly property string key: "image:" + modelData.file
                        icon: modelData.icon
                        name: modelData.name
                        bad: !!Store.wrong[key] || news?.state === "failed"
                        note: Store.wrong[key] || (Store.jobs[key] ? Store.jobs[key].text : Store.checking ? "Looking for a newer version" : !news ? "" : news.state === "newer" ? (modelData.version ? modelData.version + " → " : "") + news.version + ", " + Files.size(news.size) : news.state === "current" ? "Up to date" : news.state === "failed" ? news.why : "Its maker doesn't say where updates are")
                        DotBar { visible: !!Store.jobs[im.key]; anchors.verticalCenter: parent.verticalCenter; columns: 16; rows: 2; pitch: 7; dot: 4; value: Store.jobs[im.key]?.part ?? 0; last: Theme.second }
                        Pick { visible: im.news?.state === "newer" && !Store.jobs[im.key]; anchors.verticalCenter: parent.verticalCenter; text: "Update"; main: true; onTapped: Store.renew(Object.assign({}, im.news, { name: im.modelData.name })) }
                    }
                }
                Label { topPadding: 6; width: parent.width; text: "A new version is only kept when its checksum is right."; size: 12; color: Theme.soft }
            }
        }
    }
    Component {
        id: installed
        Column {
            id: mine
            spacing: 34
            readonly property var apps: [].concat(...["flatpak", "apt"].map(k => Object.keys(Store.have[k]).map(id => Object.assign({ kind: k, id }, Store.have[k][id])))).sort((a, b) => a.name.localeCompare(b.name))
            Column {
                width: parent.width
                Repeater {
                    model: ScriptModel { values: mine.apps; objectProp: "id" }
                    Entry_ {
                        id: app
                        required property var modelData
                        name: modelData.name
                        icon: modelData.icon
                        note: ({ flatpak: "Flathub", apt: "Ubuntu" })[modelData.kind] + ", " + modelData.version.replace(/^\d+:/, "").replace(/[-+~].*$/, "")
                        Button { anchors.verticalCenter: parent.verticalCenter; size: 30; flat: true; icon: Icons.bin; visible: !Store.jobs[app.modelData.kind + ":" + app.modelData.id]; onTapped: Store.drop(app.modelData.name, app.modelData) }
                        Get { anchors.verticalCenter: parent.verticalCenter; name: app.modelData.name; from: app.modelData }
                    }
                }
            }
            Column {
                visible: Store.have.images.length > 0
                width: parent.width
                Label { text: "AppImages"; size: 16; strong: true; bottomPadding: 6 }
                Repeater {
                    model: Store.have.images
                    Entry_ {
                        id: im2
                        required property var modelData
                        name: modelData.name
                        icon: modelData.icon
                        note: [modelData.version, Files.size(modelData.size), modelData.launcher ? "" : "not in the launcher"].filter(Boolean).join(", ")
                        Button { anchors.verticalCenter: parent.verticalCenter; size: 30; flat: true; icon: Icons.bin; onTapped: Store.shed(im2.modelData) }
                        Pick { visible: !im2.modelData.launcher; anchors.verticalCenter: parent.verticalCenter; text: "Add to launcher"; onTapped: Store.run("image:" + im2.modelData.file, im2.modelData.name, ["add", "image", im2.modelData.file], false, null) }
                        Pick { anchors.verticalCenter: parent.verticalCenter; text: "Open"; onTapped: Launch.file(im2.modelData.file) }
                    }
                }
            }
        }
    }
    Sheet {
        id: sure
        property var what: null
        on: Store.sure !== null
        Connections { target: Store; function onSureChanged(): void { if (Store.sure) sure.what = Store.sure; } }
        title: what?.title ?? ""
        note: what?.note ?? ""
        yes: what?.yes ?? ""
        bad: what?.bad ?? false
        bare: !(what?.gone.length)
        function close(): void { Store.sure = null; }
        onAccepted: { const run = what.run; close(); run(); }
        Label { width: parent.width; text: (sure.what?.gone ?? []).slice(0, 24).join(", ") + ((sure.what?.gone.length ?? 0) > 24 ? " and " + (sure.what.gone.length - 24) + " more" : ""); size: 13; value: false; wrapMode: Text.Wrap; maximumLineCount: 8 }
    }
    Shortcut { sequence: "Escape"; enabled: Store.sure === null; onActivated: if (Store.app) Store.app = null; else if (Store.words) Store.words = ""; else Store.shown = false }
    Shortcut { sequence: "Ctrl+F"; onActivated: search.input.forceActiveFocus() }
}
