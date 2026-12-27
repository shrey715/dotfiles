pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 22
    property var folders: []         // { key, path }
    property bool recent: true
    property int age: -1             // days, -1 for ever
    property var flats: []           // { id, name, shares: { network, home } }
    property bool sure: false
    readonly property string home: Quickshell.env("HOME")

    Process {
        id: look
        running: true
        command: ["sh", "-c", `
            for k in DESKTOP DOWNLOAD DOCUMENTS PICTURES MUSIC VIDEOS TEMPLATES PUBLICSHARE; do echo "folder|$k|$(xdg-user-dir $k)"; done
            echo "recent|$(gsettings get org.gnome.desktop.privacy remember-recent-files)|$(gsettings get org.gnome.desktop.privacy recent-files-max-age)"
            flatpak list --app --columns=application,name 2> /dev/null | sort -u | while IFS="$(printf '\\t')" read -r id name; do
                p=$(flatpak info --show-permissions "$id" 2> /dev/null)
                n=0; f=0
                echo "$p" | grep -q '^shared=.*network' && n=1
                echo "$p" | grep -qE '^filesystems=(.*;)?(home|host)(:[a-z]+)?;' && f=1
                echo "flat|$id|$name|$n|$f"
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const folders = [], flats = [];
                for (const line of text.trim().split("\n")) {
                    const w = line.split("|");
                    if (w[0] === "folder") folders.push({ key: w[1], path: w[2] });
                    else if (w[0] === "recent") { root.recent = w[1] === "true"; root.age = Number(w[2]); }
                    else if (w[0] === "flat") flats.push({ id: w[1], name: w[2], network: w[3] === "1", home: w[4] === "1" });
                }
                root.folders = folders;
                root.flats = flats;
            }
        }
    }
    Process { id: put; onExited: look.running = true }
    function run(...words): void { put.command = words; put.running = true; }

    Group {
        title: "Folders"
        Repeater {
            model: root.folders
            Line {
                id: folder
                required property var modelData
                name: ({ DESKTOP: "Desktop", DOWNLOAD: "Downloads", DOCUMENTS: "Documents", PICTURES: "Pictures", MUSIC: "Music", VIDEOS: "Videos", TEMPLATES: "Templates", PUBLICSHARE: "Public" })[modelData.key]
                Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 330); elide: Text.ElideLeft; text: folder.modelData.path.replace(root.home, "~"); size: 13; color: Theme.soft }
                Pick { anchors.verticalCenter: parent.verticalCenter; text: "Change"; onTapped: root.run("sh", "-c", 'd=$(zenity --file-selection --directory --title="$1" --filename="$2/") || exit 0; xdg-user-dirs-update --set "$1" "$d"', folder.modelData.key, folder.modelData.key, folder.modelData.path) }
            }
        }
    }
    Group {
        title: "History"
        Line { name: "Recent files"; Switch { anchors.verticalCenter: parent.verticalCenter; on: root.recent; onToggled: root.run("gsettings", "set", "org.gnome.desktop.privacy", "remember-recent-files", on ? "false" : "true") } }
        Line {
            visible: root.recent
            name: "Keep for"
            Repeater { model: [{ t: "1 day", v: 1 }, { t: "1 week", v: 7 }, { t: "1 month", v: 30 }, { t: "Forever", v: -1 }]; Pick { required property var modelData; anchors.verticalCenter: parent.verticalCenter; text: modelData.t; on: root.age === modelData.v; onTapped: root.run("gsettings", "set", "org.gnome.desktop.privacy", "recent-files-max-age", String(modelData.v)) } }
        }
        Line { name: "Clipboard history"; Flip { setting: "keepClips" } }
        Line {
            name: "Clear history"
            Pick {
                anchors.verticalCenter: parent.verticalCenter
                bad: true
                text: root.sure ? "Confirm" : "Clear"
                onTapped: { if (root.sure) { Clips.wipe(); root.run("rm", "-f", "--", root.home + "/.local/share/recently-used.xbel"); } root.sure = !root.sure; unsure.restart(); }
                Timer { id: unsure; interval: 3000; onTriggered: root.sure = false }
            }
        }
    }
    Group {
        title: "Screen capture"
        Line { id: asking; property bool was; Component.onCompleted: was = Prefs.now.askRecord; name: "Ask before screen recording"; Label { visible: Prefs.now.askRecord !== asking.was; anchors.verticalCenter: parent.verticalCenter; text: "Applies at next login"; size: 13; color: Theme.soft } Flip { setting: "askRecord" } }
    }
    Group {
        visible: root.flats.length > 0
        title: "Flatpak permissions"
        Repeater {
            model: ScriptModel { values: root.flats; objectProp: "id" }
            Line {
                id: flat
                required property var modelData
                readonly property var it: root.flats.find(f => f.id === modelData.id) ?? modelData
                name: it.name
                picture: Apps.icon(it.id)
                Pick { anchors.verticalCenter: parent.verticalCenter; text: "Network"; on: flat.it.network; onTapped: root.run("flatpak", "override", "--user", on ? "--unshare=network" : "--share=network", flat.it.id) }
                Pick { anchors.verticalCenter: parent.verticalCenter; text: "All files"; on: flat.it.home; onTapped: root.run("flatpak", "override", "--user", ...(on ? ["--nofilesystem=home", "--nofilesystem=host"] : ["--filesystem=home"]), flat.it.id) }
            }
        }
    }
}
