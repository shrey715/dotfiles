pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    Group {
        Level { name: "Size"; setting: "dockSize"; low: 28; high: 72; step: 2 }
        Line { name: "Magnify on hover"; Flip { setting: "dockGrow" } }
        Line { name: "Window previews"; Flip { setting: "dockPreviews" } }
        Line { name: "Notification badges"; Flip { setting: "dockCount" } }
        Line { name: "Download activity"; Flip { setting: "dockFetch" } }
        Line { name: "Drag apps out to open them there"; Flip { setting: "dockCarry" } }
        Line { name: "Show unpinned apps"; Flip { setting: "dockOthers" } }
        Line { name: "Current workspace only"; Flip { setting: "dockHere" } }
    }
    Group {
        title: "Auto-hide"
        component Way: Choice { values: [{ text: "Never", value: "never" }, { text: "Empty desktop", value: "bare" }, { text: "Open windows", value: "room" }, { text: "Always", value: "always" }] }
        Line { name: "Tiled workspaces"; Way { setting: "dockHide" } }
        Line { name: "Floating workspaces"; Way { setting: "dockHideFree" } }
        Level { name: "Delay"; idle: Prefs.now.dockHide === "never" && Prefs.now.dockHideFree === "never"; note: idle ? "Auto-hide is off" : ""; setting: "dockStay"; low: 0.1; high: 3; step: 0.1; unit: " s" }
    }
    Group {
        title: "Click"
        Line { name: "Focused app"; Choice { setting: "dockClick"; values: [{ text: "Minimize", value: "minimize" }, { text: "Next window", value: "next" }, { text: "None", value: "none" }] } }
        Line { name: "Middle click"; Choice { setting: "dockMiddle"; values: [{ text: "New window", value: "new" }, { text: "Close", value: "close" }, { text: "Minimize", value: "minimize" }] } }
    }
    Group {
        title: "Pinned"
        Repeater {
            model: ScriptModel { values: Order.apps }
            Line {
                id: app
                required property string modelData
                readonly property var entry: DesktopEntries.applications.values.length ? DesktopEntries.byId(modelData) : null
                readonly property int at: Order.apps.indexOf(modelData)
                name: entry?.name ?? modelData
                picture: Apps.picture(entry?.icon ?? "")
                Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.up; enabled: app.at > 0; onClicked: Order.move(app.at, app.at - 1) }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.down; enabled: app.at < Order.apps.length - 1; onClicked: Order.move(app.at, app.at + 1) }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: Order.unpin(app.modelData) }
            }
        }
        Field { id: search; width: parent.width; placeholderText: "Pin app" }
        Repeater {
            model: ScriptModel { values: { const words = search.text.trim().toLowerCase(); return words ? DesktopEntries.applications.values.filter(a => !a.noDisplay && !Order.apps.includes(a.id) && a.name.toLowerCase().includes(words)).sort((a, b) => a.name.localeCompare(b.name)).slice(0, 6) : []; } }
            Line { id: found; required property var modelData; name: modelData.name; picture: Apps.picture(modelData.icon); Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: { Order.pin(found.modelData.id, -1); search.text = ""; } } }
        }
    }
}
