pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.parts
import qs.services

// How the windows of an app always open.
Column {
    id: root
    spacing: 14
    Component.onDestruction: Prefs.ruleOf = ""

    Repeater {
        model: ScriptModel { values: Prefs.now.rules; objectProp: "app" }
        Entry {
            id: one
            required property var modelData
            readonly property var r: Prefs.now.rules.find(x => x.app === modelData.app) ?? modelData
            function put(what: var): void { Prefs.rule(r.app, r.name, Object.assign({ keep: true }, what)); }
            component Row2: Item { default property alias picks: flow.data; property string name; width: parent.width; height: flow.height + 6; Label { x: 2; y: 7; text: parent.name; size: 13; color: Theme.soft } Flow { id: flow; x: 150; width: parent.width - 150; spacing: 6 } }
            width: root.width
            name: r.name || r.app
            icon: Icons.window
            note: [r.space ? "Workspace " + (Prefs.now.spaceNames[r.space] || r.space) : "", r.float === "yes" ? "Floating" : r.float === "no" ? "Tiled" : "", r.big ? "Maximized" : "", r.pin ? "All workspaces" : "", r.clear ? Math.round(r.clear * 100) + "%" : "", r.awake ? "Prevents sleep" : "", r.hidden ? "Hidden from sharing" : ""].filter(Boolean).join("  ·  ")
            open: Prefs.ruleOf === r.app
            onTapped: Prefs.ruleOf = open ? "" : r.app
            side: Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: Prefs.set("rules", Prefs.now.rules.filter(x => x.app !== one.r.app)) }
            Column {
                width: parent.width
                spacing: 6
                Row2 { name: "Workspace"; Pick { text: "Current"; on: !one.r.space; onClicked: one.put({ space: 0 }) } Repeater { model: Math.max(8, Prefs.now.spaceCount * 2); Pick { required property int index; text: Prefs.now.spaceNames[index + 1] || String(index + 1); on: one.r.space === index + 1; onClicked: one.put({ space: index + 1 }) } } }
                Row2 { name: "Window"; Pick { text: "Default"; on: !one.r.float; onClicked: one.put({ float: "" }) } Pick { text: "Floating"; on: one.r.float === "yes"; onClicked: one.put({ float: "yes" }) } Pick { text: "Tiled"; on: one.r.float === "no"; onClicked: one.put({ float: "no", size: 0 }) } Pick { text: "Maximized"; on: !!one.r.big; onClicked: one.put({ big: !one.r.big }) } }
                Row2 { visible: one.r.float === "yes"; name: "Size"; Repeater { model: [0, 40, 60, 80, 90]; Pick { required property int modelData; text: modelData ? modelData + "%" : "Default"; on: (one.r.size ?? 0) === modelData; onClicked: one.put({ size: modelData }) } } }
                Row2 { name: "Opacity"; Repeater { model: [1, 0.95, 0.9, 0.8, 0.7]; Pick { required property real modelData; text: Math.round(modelData * 100) + "%"; on: (one.r.clear || 1) === modelData; onClicked: one.put({ clear: modelData === 1 ? 0 : modelData }) } } }
                Row2 { name: "Options"; Pick { text: "All workspaces"; on: !!one.r.pin; onClicked: one.put({ pin: !one.r.pin }) } Pick { text: "Prevent sleep"; on: !!one.r.awake; onClicked: one.put({ awake: !one.r.awake }) } Pick { text: "Hide from sharing"; on: !!one.r.hidden; onClicked: one.put({ hidden: !one.r.hidden }) } }
            }
        }
    }
    Group {
        title: "Add app"
        Repeater {
            // What is open now, because that is certain to match
            model: ScriptModel { values: { const seen = []; for (const w of Hyprland.toplevels.values) { const c = w.lastIpcObject?.class; if (c && !c.includes("quickshell") && !seen.includes(c) && !Prefs.now.rules.some(r => r.app === c)) seen.push(c); } return seen; } }
            Line { id: open; required property string modelData; readonly property string title: Apps.entry(modelData)?.name || modelData; name: title; picture: Apps.icon(modelData); Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: { Prefs.rule(open.modelData, open.title, { keep: true }); Prefs.ruleOf = open.modelData; } } }
        }
        Field { id: search; width: parent.width; placeholderText: "Search apps" }
        Repeater {
            model: ScriptModel { values: { const words = search.text.trim().toLowerCase(); return words ? DesktopEntries.applications.values.filter(a => !a.noDisplay && a.name.toLowerCase().includes(words)).slice(0, 6) : []; } }
            Line { id: app; required property var modelData; readonly property string known: modelData.startupClass || modelData.id; name: modelData.name; picture: Apps.picture(modelData.icon); Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: { Prefs.rule(app.known, app.modelData.name, { keep: true }); Prefs.ruleOf = app.known; search.text = ""; } } }
        }
    }
    Component.onCompleted: Hyprland.refreshToplevels()
}
