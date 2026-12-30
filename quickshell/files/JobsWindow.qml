pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services

// How far copying is, when no file manager is open to show it. It stays in the corner (hypr/rules.lua).
FloatingWindow {
    id: root
    title: "File operations"
    visible: true
    readonly property var jobs: Jobs.list.filter(j => j.grown && !j.quiet)
    implicitWidth: 420
    implicitHeight: 24 + 74 * Math.min(3, Math.max(1, jobs.length))
    color: Theme.ground
    onClosed: { for (const j of jobs) j.quiet = true; }
    Column {
        x: 18; y: 12
        width: parent.width - 36
        spacing: 12
        Repeater { model: ScriptModel { values: root.jobs } Progress { required property var modelData; job: modelData; width: parent.width } }
    }
}
