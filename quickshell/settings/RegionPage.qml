pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    property var now: null
    property string open: ""
    Process { id: ask; running: true; command: [Prefs.ask, "region"]; stdout: StdioCollector { onStreamFinished: { try { root.now = JSON.parse(text); } catch (e) {} } } }
    Process { id: put; onExited: ask.running = true }
    function run(...words): void { put.command = words; put.running = true; }
    function title(locale: string): string { const l = Qt.locale(locale.split(".")[0]); return l.nativeLanguageName ? l.nativeLanguageName + ", " + l.nativeTerritoryName : locale; }

    component Chooser: Entry {
        id: chooser
        property var values: []
        property var title: v => v
        property string chosen
        signal picked(value: string)
        width: root.width
        open: root.open === name
        onTapped: root.open = open ? "" : name
        note: title(chosen)
        Column {
            width: parent.width
            spacing: 6
            Field { id: search; width: parent.width; placeholderText: "Search" }
            ListView {
                id: zones
                Free { view: zones }
                T.ScrollBar.vertical: Rail {}
                width: parent.width
                height: 220
                clip: true
                rebound: Settle {}
                model: ScriptModel { values: chooser.open ? chooser.values.filter(v => (v + chooser.title(v)).toLowerCase().includes(search.text.trim().toLowerCase().replace(/ /g, "_"))) : [] }
                delegate: Rectangle {
                    Press { text: value.modelData; onClicked: { root.open = ""; chooser.picked(value.modelData); } }
                    id: value
                    required property string modelData
                    readonly property bool on: modelData === chooser.chosen
                    width: ListView.view.width
                    height: 36
                    radius: Theme.row(12)
                    color: on ? Theme.chosen : over.hovered ? Theme.raised : "transparent"
                    Label { x: 12; anchors.verticalCenter: parent.verticalCenter; text: chooser.title(value.modelData); color: Theme.ink }
                    HoverHandler { id: over }
                }
            }
        }
    }
    Group {
        title: "Clock"
        Line { name: "24-hour clock"; Flip { setting: "clock24" } }
        Line { name: "Automatic time"; Switch { anchors.verticalCenter: parent.verticalCenter; on: root.now?.auto ?? false; onToggled: root.run("timedatectl", "set-ntp", on ? "false" : "true") } }
        Line { name: "First day of week"; Choice { setting: "weekStart"; values: [{ text: "Default", value: -1 }, { text: "Sunday", value: 0 }, { text: "Monday", value: 1 }] } }
    }
    Chooser { icon: Icons.globe; name: "Time zone"; chosen: root.now?.zone ?? ""; values: root.now?.zones ?? []; title: v => v.replace(/_/g, " "); onPicked: value => root.run("timedatectl", "set-timezone", value) }
    Chooser { icon: Icons.letter; name: "Language"; chosen: root.now?.language ?? ""; values: root.now?.locales ?? []; title: v => root.title(v); onPicked: value => { root.run("localectl", "set-locale", "LANG=" + value, "LC_TIME=" + root.now.formats); Ui.show({ kind: "words", icon: Icons.globe, text: "Applies at next login" }, 3000); } }
    Chooser { icon: Icons.list; name: "Date format"; chosen: root.now?.formats ?? ""; values: root.now?.locales ?? []; title: v => root.title(v) + "  ·  " + new Date().toLocaleDateString(Qt.locale(v.split(".")[0]), Locale.ShortFormat); onPicked: value => { root.run("localectl", "set-locale", "LANG=" + root.now.language, "LC_TIME=" + value); Ui.show({ kind: "words", icon: Icons.globe, text: "Applies at next login" }, 3000); } }
}
