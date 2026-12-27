pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

Column {
    spacing: 22
    Group {
        Line { name: "Do not disturb"; Switch { anchors.verticalCenter: parent.verticalCenter; on: Notifs.quiet; onToggled: Notifs.quiet = !on } }
        Line { name: "Do not disturb in full screen"; Flip { setting: "noticeFull" } }
        Line { name: "Duration"; Choice { setting: "noticeTime"; values: [{ text: "3 s", value: 3 }, { text: "5.5 s", value: 5.5 }, { text: "10 s", value: 10 }, { text: "20 s", value: 20 }] } }
    }
    Group {
        title: "Apps"
        visible: Notifs.seen.length > 0
        Repeater {
            model: ScriptModel { values: Notifs.seen }
            Line { id: app; required property string modelData; name: modelData; picture: Apps.icon(modelData); Switch { anchors.verticalCenter: parent.verticalCenter; on: !Prefs.now.noticeMuted.includes(app.modelData); onToggled: Prefs.set("noticeMuted", on ? [...Prefs.now.noticeMuted, app.modelData] : Prefs.now.noticeMuted.filter(a => a !== app.modelData)) } }
        }
    }
}
