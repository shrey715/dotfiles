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
    property var facts: []
    property int updates: -1
    Process { running: true; command: [Prefs.ask, "about"]; stdout: StdioCollector { onStreamFinished: { try { root.facts = JSON.parse(text).facts; } catch (e) {} } } }
    Process { running: true; command: [Prefs.ask, "updates"]; stdout: StdioCollector { onStreamFinished: root.updates = Number(text) } }
    Group {
        Repeater {
            model: root.facts
            Line { id: fact; required property var modelData; name: modelData[0]; Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 470); horizontalAlignment: Text.AlignRight; text: fact.modelData[1]; size: 13; color: Theme.soft } }
        }
    }
    Entry {
        width: root.width
        icon: Icons.again
        name: "Updates"
        note: root.updates < 0 ? "" : root.updates ? root.updates + (root.updates > 1 ? " packages" : " package") : "Up to date"
        side: Pick { anchors.verticalCenter: parent.verticalCenter; text: root.updates ? "Install" : "Check again"; onTapped: Launch.app(["env", "FROM_LAUNCHER=1", "kitty", "--title", "Updates", "sh", "-c", "$HOME/.local/bin/updates; read -r _"], "kitty", "") }
    }
}
