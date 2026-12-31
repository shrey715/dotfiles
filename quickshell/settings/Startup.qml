pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Apps that open when you log in: the files in ~/.config/autostart, where apps put themselves too.
Column {
    id: root
    spacing: 34
    property var list: []
    Process { id: ask; running: true; command: [Prefs.ask, "startup"]; stdout: StdioCollector { onStreamFinished: { try { root.list = JSON.parse(text); } catch (e) {} } } }
    Process { id: put; onExited: ask.running = true }
    function run(...words): void { put.command = [Prefs.ask, ...words]; put.running = true; }

    Group {
        visible: root.list.length > 0
        Repeater {
            model: ScriptModel { values: root.list; objectProp: "file" }
            Line { id: one; required property var modelData; name: modelData.name; picture: Apps.picture(modelData.icon || modelData.id); Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: root.run("drop", one.modelData.file) } }
        }
    }
    Group {
        title: "Startup apps"
        Field { id: search; width: parent.width; placeholderText: "Search apps" }
        Repeater {
            model: ScriptModel {
                values: {
                    const words = search.text.trim().toLowerCase();
                    return DesktopEntries.applications.values.filter(a => !a.noDisplay && !root.list.some(l => l.id === a.id) && a.name.toLowerCase().includes(words)).sort((a, b) => a.name.localeCompare(b.name)).slice(0, words ? 8 : 0);
                }
            }
            Line { id: app; required property var modelData; name: modelData.name; picture: Apps.picture(modelData.icon); Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: root.run("add", app.modelData.id) } }
        }
    }
    // Links to your scripts, in ~/.config/desktop/login.d, logout.d and so on
    component Scripts: Group {
        id: scripts
        property string folder
        property var files: []
        property alias head: top.data
        Column { id: top; width: parent.width; spacing: 4 }
        onFolderChanged: Qt.callLater(() => see.running = true)
        Process { id: see; running: true; command: ["sh", "-c", 'mkdir -p "$1" && ls -1 "$1"', "see", Quickshell.env("HOME") + "/.config/desktop/" + scripts.folder]; stdout: StdioCollector { onStreamFinished: scripts.files = text.split("\n").filter(Boolean) } }
        Process { id: change; onExited: see.running = true }
        Repeater {
            model: scripts.files
            Line { id: script; required property string modelData; name: modelData; Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: { change.command = ["rm", "-f", "--", Quickshell.env("HOME") + "/.config/desktop/" + scripts.folder + "/" + script.modelData]; change.running = true; } } }
        }
        Pick { text: "Add script"; icon.name: Icons.plus; onClicked: { change.command = ["sh", "-c", 'f=$("$HOME/.local/bin/desk-files" --title="Script") || exit 0; [ -x "$f" ] || chmod u+x "$f"; ln -sfn "$f" "$HOME/.config/desktop/$1/$(basename "$f")"', "add", scripts.folder]; change.running = true; } }
    }
    Scripts { title: "Login scripts"; folder: "login.d" }
    Scripts { title: "Logout scripts"; folder: "logout.d" }
    Scripts {
        id: events
        property var kind: Events.kinds[0]
        title: "Scripts on events"
        folder: kind.folder + ".d"
        head: [Flow { width: parent.width; spacing: 6; bottomPadding: 6; Repeater { model: Events.kinds; Pick { required property var modelData; text: modelData.name; on: events.kind.folder === modelData.folder; onClicked: events.kind = modelData } } }, Label { x: 10; visible: text !== ""; text: events.kind.gives ? "Your script gets: " + events.kind.gives.toLowerCase() : ""; size: 12; color: Theme.soft; bottomPadding: 4 }]
    }
    Group {
        title: "Session"
        Line { name: "Confirm logout"; Flip { setting: "leaveAsk" } }
        Line { name: "Restore previous session"; Flip { setting: "restoreApps" } }
    }
}
