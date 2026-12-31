pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Each mode with what it changes and when it starts. The switch turns it on now.
Column {
    id: root
    spacing: 8
    property string open: ""
    readonly property var icons: ["sliders", "moon", "sun", "film", "pad", "note", "page", "bell", "eye", "bolt"]
    component Picks: Repeater {
        id: picks
        property string now
        property var values: []
        signal chosen(value: string)
        model: values
        Pick { required property var modelData; anchors.verticalCenter: parent?.verticalCenter; text: modelData.text; on: picks.now === modelData.value; onClicked: picks.chosen(modelData.value) }
    }
    component Time: Row {
        id: time
        property string at
        signal chosen(value: string)
        function step(by: int): void { const [h, m] = (at || "0:00").split(":").map(Number), t = (h * 60 + m + by + 1440) % 1440; chosen(String(Math.floor(t / 60)).padStart(2, "0") + ":" + String(t % 60).padStart(2, "0")); }
        height: 46
        spacing: 8
        Button { anchors.verticalCenter: parent.verticalCenter; size: 28; icon.name: Icons.back; onClicked: time.step(-15) }
        Dots { anchors.verticalCenter: parent.verticalCenter; text: time.at; pitch: 3; dot: 2; unlit: 0; colon: Theme.second }
        Button { anchors.verticalCenter: parent.verticalCenter; size: 28; icon.name: Icons.more; onClicked: time.step(15) }
    }
    Repeater {
        model: ScriptModel { values: Moods.list; objectProp: "id" }
        Entry {
            id: one
            required property var modelData
            readonly property var it: Moods.find(modelData.id) ?? modelData
            readonly property var what: it.set ?? {}
            function put(name: string, value: var): void { const next = Object.assign({}, what); if (value) next[name] = value; else delete next[name]; Moods.put(it.id, { set: next }); }
            width: root.width
            icon: Icons[it.icon] ?? Icons.sliders
            name: it.name
            note: Moods.active === it.id ? "On" : it.by === "time" ? it.from + " to " + it.to : it.by === "wifi" ? it.wifi || "Choose a network" : it.by === "app" ? DesktopEntries.byId(it.app ?? "")?.name ?? "Choose an app" : ""
            open: root.open === it.id
            onTapped: root.open = open ? "" : it.id
            side: Switch { anchors.verticalCenter: parent.verticalCenter; on: Moods.active === one.it.id; onToggled: Moods.toggle(one.it.id) }
            Column {
                width: parent.width
                spacing: 4
                Line { name: "Do not disturb"; Switch { anchors.verticalCenter: parent.verticalCenter; on: !!one.what.quiet; onToggled: one.put("quiet", !on) } }
                Line { name: "Keep awake"; Switch { anchors.verticalCenter: parent.verticalCenter; on: !!one.what.awake; onToggled: one.put("awake", !on) } }
                Line { name: "No animations"; Switch { anchors.verticalCenter: parent.verticalCenter; on: !!one.what.still; onToggled: one.put("still", !on) } }
                Line { name: "Power mode"; Picks { now: one.what.power ?? ""; values: [{ text: "Unchanged", value: "" }, { text: "Saver", value: "saver" }, { text: "Balanced", value: "balanced" }, { text: "Performance", value: "performance" }]; onChosen: value => one.put("power", value) } }
                Label { x: 0; topPadding: 6; text: "Preset" }
                Flow { x: 0; width: parent.width; spacing: 6; bottomPadding: 6; Repeater { model: ["", ...Flavors.list.map(p => p.name)]; Pick { required property string modelData; text: modelData || "Unchanged"; on: (one.what.preset ?? "") === modelData; onClicked: one.put("preset", modelData) } } }
                Line { name: "Starts"; Picks { now: one.it.by ?? ""; values: [{ text: "By hand", value: "" }, { text: "At a time", value: "time" }, { text: "In a network", value: "wifi" }, { text: "With an app", value: "app" }]; onChosen: value => Moods.put(one.it.id, Object.assign({ by: value }, value === "time" && !one.it.from ? { from: "09:00", to: "17:00", days: [1, 2, 3, 4, 5] } : value === "wifi" && !one.it.wifi ? { wifi: Moods.wifi } : {})) } }
                Line { visible: one.it.by === "time"; name: "From"; Time { at: one.it.from ?? "09:00"; onChosen: value => Moods.put(one.it.id, { from: value }) } Label { anchors.verticalCenter: parent.verticalCenter; text: "to"; color: Theme.soft } Time { at: one.it.to ?? "17:00"; onChosen: value => Moods.put(one.it.id, { to: value }) } }
                Line {
                    visible: one.it.by === "time"
                    name: "Days"
                    Repeater { model: [1, 2, 3, 4, 5, 6, 0]; Pick { required property int modelData; readonly property var days: one.it.days ?? []; anchors.verticalCenter: parent?.verticalCenter; text: Qt.locale().dayName(modelData, Locale.ShortFormat); on: !days.length || days.includes(modelData); onClicked: { const all = days.length ? days : [0, 1, 2, 3, 4, 5, 6]; Moods.put(one.it.id, { days: all.includes(modelData) ? all.filter(d => d !== modelData) : [...all, modelData] }); } } }
                }
                Line { visible: one.it.by === "wifi"; name: "Network"; note: one.it.wifi === Moods.wifi ? "The one you are in" : ""; Field { anchors.verticalCenter: parent.verticalCenter; width: 220; height: 32; placeholderText: "Name"; Component.onCompleted: text = one.it.wifi ?? ""; onAccepted: Moods.put(one.it.id, { wifi: text.trim() }) } }
                Column {
                    visible: one.it.by === "app"
                    width: parent.width
                    Field { id: search; x: 0; width: parent.width; placeholderText: "Search apps" }
                    Repeater {
                        model: ScriptModel { values: { const w = search.text.trim().toLowerCase(); return w ? Apps.list.filter(a => a.name.toLowerCase().includes(w)).slice(0, 5) : []; } }
                        Line { id: found; required property var modelData; name: modelData.name; picture: Apps.picture(modelData.icon); Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: { Moods.put(one.it.id, { app: found.modelData.id }); search.text = ""; } } }
                    }
                }
                Line { name: "Icon"; Repeater { model: root.icons; Button { required property string modelData; anchors.verticalCenter: parent?.verticalCenter; size: 30; icon.name: Icons[modelData]; on: one.it.icon === modelData; onClicked: Moods.put(one.it.id, { icon: modelData }) } } }
                Line { name: "Name"; Field { anchors.verticalCenter: parent.verticalCenter; width: 220; height: 32; Component.onCompleted: text = one.it.name; onAccepted: if (text.trim()) Moods.put(one.it.id, { name: text.trim().slice(0, 24) }) } Pick { anchors.verticalCenter: parent.verticalCenter; text: "Delete"; bad: true; onClicked: Moods.drop(one.it.id) } }
            }
        }
    }
    Group {
        Item {
            width: parent.width
            height: 46
            function make(): void { if (!field.text.trim()) return; root.open = Moods.add(field.text); field.text = ""; }
            Field { id: field; x: 0; anchors.verticalCenter: parent.verticalCenter; width: parent.width - add.width - 18; height: 34; placeholderText: "Name of a new mode"; onAccepted: parent.make() }
            Pick { id: add; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } text: "Create"; icon.name: Icons.plus; onClicked: parent.make() }
        }
    }
}
