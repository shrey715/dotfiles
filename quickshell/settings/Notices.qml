pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

Column {
    spacing: 34
    Group {
        title: "Do not disturb"
        Line { name: Notifs.said || "On"; Switch { anchors.verticalCenter: parent.verticalCenter; on: Notifs.quiet; onToggled: Notifs.hush(!on, 0) } }
        Line { name: "In full screen"; Flip { setting: "noticeFull" } }
        Line { name: "Every day"; Flip { setting: "quietPlan" } }
        Line { visible: Prefs.now.quietPlan; name: "Start"; Hour { setting: "quietFrom" } }
        Line { visible: Prefs.now.quietPlan; name: "End"; Hour { setting: "quietTo" } }
        Line {
            name: "Durations"
            Repeater {
                model: Prefs.now.quietTimes
                Pick { required property int modelData; anchors.verticalCenter: parent?.verticalCenter; text: Notifs.lasting(modelData); icon.name: Icons.close; bad: true; onClicked: Prefs.set("quietTimes", Prefs.now.quietTimes.filter(t => t !== modelData)) }
            }
            Field {
                anchors.verticalCenter: parent.verticalCenter
                visible: Prefs.now.quietTimes.length < 5
                width: 92
                height: 32
                placeholderText: "45 min"
                onAccepted: { const t = Times.time(text); if (!t || t.ms < 60000) return; Prefs.set("quietTimes", [...new Set([...Prefs.now.quietTimes, Math.round(t.ms / 60000)])].sort((a, b) => a - b)); text = ""; }
            }
        }
        Line { name: "Morning"; Hour { setting: "quietMorning" } }
    }
    Group {
        Line { name: "Duration"; Choice { setting: "noticeTime"; values: [{ text: "3 s", value: 3 }, { text: "5.5 s", value: 5.5 }, { text: "10 s", value: 10 }, { text: "20 s", value: 20 }] } }
        Line { name: "History"; Flip { setting: "noticePast" } }
    }
    Group {
        title: "Apps"
        visible: Notifs.seen.length > 0
        Repeater {
            model: ScriptModel { values: Notifs.seen }
            Line {
                id: app
                required property string modelData
                readonly property string now: Prefs.now.noticeMuted.includes(modelData) ? "Off" : Prefs.now.noticeAlways.includes(modelData) ? "Always" : "On"
                name: modelData
                picture: Apps.icon(modelData)
                Repeater {
                    model: ["Off", "On", "Always"]
                    Pick {
                        required property string modelData
                        anchors.verticalCenter: parent?.verticalCenter
                        text: modelData
                        on: app.now === modelData
                        onClicked: Prefs.change({ noticeMuted: [...Prefs.now.noticeMuted.filter(a => a !== app.modelData), ...(modelData === "Off" ? [app.modelData] : [])], noticeAlways: [...Prefs.now.noticeAlways.filter(a => a !== app.modelData), ...(modelData === "Always" ? [app.modelData] : [])] })
                    }
                }
            }
        }
    }
}
