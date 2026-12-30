pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.files
import qs.parts
import qs.services

// What a file is, before it is installed: an AppImage, a package for Ubuntu or a Flatpak. Nothing of it runs to find that out.
FloatingWindow {
    id: root
    title: "Install app"
    visible: Store.file !== ""
    implicitWidth: 520
    implicitHeight: 410
    color: Theme.card
    onClosed: Store.file = ""
    readonly property var it: Store.about
    readonly property bool image: it?.kind === "image"
    readonly property string key: "file:" + Store.file
    readonly property var job: Store.jobs[key] ?? null
    readonly property var plan: Store.then
    readonly property bool blocked: it?.kind === "deb" && (plan?.kept ?? "") !== ""
    function start(): void {
        const file = Store.file, name = it.name || Jobs.nameOf(file), kind = ({ image: "image", deb: "deb", bundle: "bundle", ref: "ref" })[it.kind];
        Store.run(key, name, ["add", kind, file], false, code => { if (!code && Store.file === file) Store.file = ""; });
    }
    SheetBody {
        id: body
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        focus: true
        title: root.it ? (root.it.had ? "Replace " : "Install ") + (root.it.name || Jobs.nameOf(Store.file)) + "?" : Store.problem ? "This can't be installed" : "Reading the file"
        note: Store.problem || (root.it?.text ?? Jobs.nameOf(Store.file))
        good: root.it !== null && !root.blocked && !root.job && (root.it.kind !== "deb" || root.plan !== null)
        yes: root.it ? root.job ? "Installing" : "Install" : ""
        no: root.it ? "Cancel" : "Close"
        also: root.image && !root.job ? [{ text: "Open without installing", run: () => { Launch.app(["sh", "-c", 'chmod u+x -- "$1" && GTK_USE_PORTAL=1 exec "$1"', "once", Store.file], Jobs.nameOf(Store.file), ""); Store.file = ""; } }] : []
        bare: !root.it
        onAccepted: root.start()
        onGone: Store.file = ""
        Row {
            width: parent.width
            spacing: 18
            Face { size: 72; icon: root.it?.icon ?? ""; name: root.it?.name || Jobs.nameOf(Store.file) }
            Column {
                width: parent.width - 90
                spacing: 7
                component Fact: Item { id: fact; property string name; property string value; property bool bad: false; visible: value !== ""; width: parent.width; height: said.height; Label { text: fact.name; size: 13; color: Theme.soft } Label { id: said; x: 104; width: parent.width - x; text: fact.value; size: 13; value: false; wrapMode: Text.Wrap; maximumLineCount: 4; color: fact.bad ? Theme.alert : Theme.ink } }
                Fact { name: "What"; value: ({ image: "AppImage, a program in one file", deb: "Package for Ubuntu", bundle: "Flatpak app", ref: "Flatpak app, downloaded from its maker" })[root.it?.kind] ?? "" }
                Fact { name: "Version"; value: (root.it?.version ?? "") + (root.it?.had && root.it.had !== "?" ? (root.it.version ? ", " : "") + root.it.had + " is installed" : root.it?.had ? "An older one is installed" : "") }
                Fact { name: "Size"; value: root.it ? Files.size(root.it.room || root.it.size) : "" }
                Fact { name: "From"; value: root.it?.maker ?? "" }
                Fact { name: "Address"; value: root.it?.kind === "ref" ? root.it.home : "" }
                Fact { name: "Goes to"; value: !root.image ? "" : root.it.here ? "Stays in AppImages, and gets a place in the launcher" : "AppImages in your home folder, and the launcher" }
                Fact { name: "Updates"; value: root.image ? root.it.updates ? "From " + (/^gh-/.test(root.it.updates) ? "GitHub, " + root.it.updates.split("|").slice(1, 3).join("/") : root.it.updates.split("|")[1] ?? "").replace(/^https:\/\//, "") : "Its maker doesn't say where" : "" }
                Fact { name: "May"; value: (root.it?.may ?? []).join(". ") }
                Fact { name: "Also"; value: root.it?.kind === "deb" && root.plan ? root.plan.add.length > 1 ? "Installs " + (root.plan.add.length - 1) + " more packages" : "" : "" }
                Fact { name: "Removes"; bad: true; value: (root.plan?.gone ?? []).slice(0, 12).join(", ") }
            }
        }
        Label { visible: root.blocked; width: parent.width; text: root.plan?.kept + " is needed by this desktop, so this can't be installed."; size: 13; color: Theme.alert; wrapMode: Text.Wrap; maximumLineCount: 3 }
        Label { visible: root.it !== null && !root.blocked; width: parent.width; size: 13; color: Theme.soft; wrapMode: Text.Wrap; maximumLineCount: 4; text: root.it?.kind === "deb" ? "A package may do everything on this computer" + (root.it.runs.length ? ", and this one runs a program of its own while it is installed" : "") + ". Only install it if you trust where it is from." : root.image ? "An AppImage may do everything you may do. Only open it if you trust where it is from." : "" }
        DotBar { visible: root.job !== null; columns: Math.floor(parent.width / pitch); rows: 2; value: root.job?.part ?? 0; last: Theme.second }
        Label { visible: text !== ""; width: parent.width; text: Store.wrong[root.key] ?? ""; size: 13; color: Theme.alert; wrapMode: Text.Wrap; maximumLineCount: 4 }
    }
    Shortcut { sequence: "Escape"; onActivated: Store.file = "" }
}
