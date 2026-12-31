pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Calendars to follow, by the link that Google, Apple, Outlook and others give (iCal).
Column {
    id: root
    spacing: 34
    Group {
        visible: Agenda.links.length > 0
        Repeater {
            model: ScriptModel { values: Agenda.links; objectProp: "id" }
            Line {
                id: one
                required property var modelData
                readonly property var it: Agenda.links.find(l => l.id === modelData.id) ?? modelData
                name: it.name
                Label { anchors.verticalCenter: parent.verticalCenter; text: one.it.problem || (one.it.when ? Prefs.clock(new Date(one.it.when * 1000)) : ""); size: 13; color: one.it.problem ? Theme.alert : Theme.soft }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: Agenda.leave(one.it.id) }
            }
        }
        Pick { text: Agenda.busy ? "Refreshing" : "Refresh"; icon.name: Icons.again; onClicked: Agenda.fetch() }
    }
    Group {
        title: "Add calendar"
        gap: 8
        Field { id: name; width: parent.width; placeholderText: "Name"; onAccepted: link.focusIt() }
        Secret { id: link; width: parent.width; placeholderText: "iCal URL"; onGiven: text => Agenda.follow(name.text.trim(), text) }
        Label { visible: text !== ""; x: 0; text: Agenda.busy ? "Connecting" : Agenda.problem; size: 13; color: Agenda.problem ? Theme.alert : Theme.soft }
    }
    Connections { target: Agenda; function onLinksChanged(): void { name.text = ""; } }
    Group { Line { name: "Reminder"; Choice { setting: "remind"; values: [{ text: "Never", value: -1 }, { text: "At start", value: 0 }, { text: "5 min", value: 5 }, { text: "10 min", value: 10 }, { text: "30 min", value: 30 }] } } }
}
