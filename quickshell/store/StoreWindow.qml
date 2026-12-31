pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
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
    function walk(by: int): void { for (let i = parts.findIndex(p => p.id === Store.view) + by; parts[i]; i += by) if (!parts[i].head) { Store.go(parts[i].id); return rows.itemAt(i).key.forceActiveFocus(Qt.TabFocusReason); } }
    readonly property var parts: [{ id: "discover", name: "Discover", icon: Icons.search }, { id: "updates", name: "Updates", icon: Icons.fetch, count: Store.count }, { id: "installed", name: "Installed", icon: Icons.check }, { head: "Kinds" }, ...Store.kinds.map(k => ({ id: k[0], name: k[1], icon: k[2] }))]
    readonly property string at: Store.app ? "app:" + Store.app.name : Store.view

    Item {
        id: side
        width: 224
        height: parent.height
        Field { id: search; x: 14; y: 18; width: parent.width - 28; placeholderText: "Search apps"; onTextChanged: Store.words = text; Connections { target: Store; function onWordsChanged(): void { if (search.text !== Store.words) search.text = Store.words; } } Component.onCompleted: forceActiveFocus() }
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
                color: Theme.raised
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
                        readonly property alias key: over
                        required property int index
                        readonly property var it: root.parts[index]
                        readonly property bool on: it.id === Store.view
                        width: parent.width
                        height: it.head ? 38 : 34
                        Label { visible: !!one.it.head; x: 12; anchors { bottom: parent.bottom; bottomMargin: 6 } text: one.it.head ?? ""; size: 12; color: Theme.soft }
                        Rectangle { visible: !one.it.head; anchors.fill: parent; radius: Theme.row(14); color: Theme.raised; opacity: over.hovered && !one.on ? 0.7 : 0; Fade on opacity {} }
                        Icon { visible: !one.it.head; x: 12; anchors.verticalCenter: parent.verticalCenter; path: one.it.icon ?? ""; size: 17; lit: one.on; color: one.on ? Theme.ink : Theme.soft }
                        Label { visible: !one.it.head; x: 40; anchors.verticalCenter: parent.verticalCenter; text: one.it.name ?? ""; strong: one.on }
                        Label { visible: (one.it.count ?? 0) > 0; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: one.it.count ?? ""; size: 12; color: Theme.second; strong: true }
                        Press { id: over; walk: root.walk; focusPolicy: one.on || activeFocus ? Qt.TabFocus : Qt.NoFocus; visible: !one.it.head; round: Theme.row(14); text: one.it.name ?? ""; onClicked: Store.go(one.it.id) }
                    }
                }
            }
        }
    }

    Flickable {
        id: view
        Free { view: view }
        T.ScrollBar.vertical: Rail {}
        x: 224
        width: parent.width - x
        height: parent.height
        contentHeight: page.y + (page.item?.height ?? 0) + 40
        clip: true
        rebound: Settle {}
        property var kept: ({})                 // how far down each page was
        property string was: ""
        Button { id: back; x: 28; y: 24; size: 34; icon.name: Icons.back; opacity: Store.app ? 1 : 0; visible: opacity > 0; Fade on opacity {} onClicked: Store.app = null }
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
        Connections { target: root; function onAtChanged(): void { const deeper = root.at.startsWith("app:"); view.kept[view.was] = view.contentY; view.was = root.at; if (Theme.pace) { page.off = deeper ? 0.99 : view.was in view.kept ? -0.99 : 0.99; come.restart(); } view.cancelFlick(); view.contentY = deeper ? 0 : Store.view === "find" ? 0 : view.kept[root.at] ?? 0; } }
    }

    Component { id: one; Page { it: Store.app } }
    Component { id: list; Column { id: some; spacing: 12; property int most: 36; Connections { target: view; function onContentYChanged(): void { if (some.most < Store.list.length && view.contentY > view.contentHeight - view.height - 600) some.most += 24; } } Connections { target: Store; function onViewChanged(): void { some.most = 36; } } Pair { width: parent.width; apps: Store.list.slice(0, some.most) } Label { visible: Store.view === "find" && !Store.list.length; text: "No results"; color: Theme.soft } } }
    Component {
        id: discover
        Column {
            id: first
            spacing: 40
            readonly property var all: Store.front
            opacity: all ? 1 : 0
            Fade on opacity { come: 260 }
            Heroes { width: parent.width; apps: first.all?.heroes ?? [] }
            // What one wants to do, in dots
            Grid {
                id: wishes
                width: parent.width
                columns: 4
                spacing: 12
                Repeater {
                    model: Store.kinds
                    Rectangle {
                        Press { id: press; text: wish.modelData[1] ?? ""; onClicked: Store.go(wish.modelData[0]) }
                        id: wish
                        required property var modelData
                        width: (wishes.width - 36) / 4
                        height: 78
                        radius: Theme.r(18)
                        color: over.hovered ? Theme.raised : Theme.card
                        clip: true
                        scale: press.pressed ? 0.97 : 1
                        Glide on scale { time: 0.14 }
                        Behavior on color { ColorAnimation { duration: Theme.t(180) } }
                        Label { x: 16; anchors { bottom: parent.bottom; bottomMargin: 13 } text: wish.modelData[1]; strong: true }
                        DotIcon { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } path: wish.modelData[2]; pitch: 3 }
                        HoverHandler { id: over }
                    }
                }
            }
            Column { width: parent.width; spacing: 8; Label { text: "Popular now"; size: 18; strong: true } Pair { width: parent.width; ranked: true; apps: (first.all?.popular ?? []).slice(0, columns === 2 ? 8 : 9) } }
            Row {
                width: parent.width
                spacing: 24
                Story { width: (parent.width - 48) / 3; head: "App of the day"; it: first.all?.today[0] ?? null }
                Repeater { model: first.all?.stories ?? []; Story { required property var modelData; width: (first.width - 48) / 3; it: modelData } }
            }
            Lane { title: "Games"; kind: "games"; apps: first.all?.games ?? [] }
            Lane { title: "Create"; kind: "pictures"; apps: first.all?.create ?? [] }
            Lane { title: "Watch and listen"; kind: "sound"; apps: first.all?.watch ?? [] }
            Lane { title: "Work and code"; kind: "code"; apps: first.all?.work ?? [] }
            Lane { title: "On the rise"; apps: first.all?.trending ?? [] }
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
                    Pick { anchors { right: parent.right; verticalCenter: parent.verticalCenter } visible: Updates.count > 0 && !Updates.busy; highlighted: true; text: "Update all"; onClicked: Updates.run(false) }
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
                        Pick { visible: im.news?.state === "newer" && !Store.jobs[im.key]; anchors.verticalCenter: parent.verticalCenter; text: "Update"; highlighted: true; onClicked: Store.renew(Object.assign({}, im.news, { name: im.modelData.name })) }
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
                        Button { anchors.verticalCenter: parent.verticalCenter; size: 30; flat: true; icon.name: Icons.bin; visible: !Store.jobs[app.modelData.kind + ":" + app.modelData.id]; onClicked: Store.drop(app.modelData.name, app.modelData) }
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
                        Button { anchors.verticalCenter: parent.verticalCenter; size: 30; flat: true; icon.name: Icons.bin; onClicked: Store.shed(im2.modelData) }
                        Pick { visible: !im2.modelData.launcher; anchors.verticalCenter: parent.verticalCenter; text: "Add to launcher"; onClicked: Store.run("image:" + im2.modelData.file, im2.modelData.name, ["add", "image", im2.modelData.file], false, null) }
                        Pick { anchors.verticalCenter: parent.verticalCenter; text: "Open"; onClicked: Launch.file(im2.modelData.file) }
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
    Shortcut { sequence: "Ctrl+F"; onActivated: search.forceActiveFocus() }
}
