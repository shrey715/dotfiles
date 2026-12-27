pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// Where sound comes out and goes in, and how loud each app is.
Column {
    id: root
    width: Theme.panel
    spacing: Theme.gap
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var outputs: nodes.filter(n => !n.isStream && n.isSink)
    readonly property var inputs: nodes.filter(n => !n.isStream && !n.isSink)
    readonly property var apps: nodes.filter(n => n.isStream && n.isSink)
    function title(n: var): string { return n.description || n.nickname || n.name; }

    PwObjectTracker { objects: root.nodes }

    component Card: Rectangle {
        default property alias content: inner.data
        width: root.width
        height: inner.height + 24
        radius: Theme.round
        color: Theme.card
        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Column { id: inner; x: 12; y: 12; width: parent.width - 24; spacing: 6 }
    }
    component Device: Item {
        id: device
        required property PwNode modelData
        property bool chosen: false
        signal picked
        width: parent?.width ?? 0
        height: 38
        Rectangle { anchors.fill: parent; radius: 12; color: hover.hovered ? Theme.raised : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } }
        Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: "transparent"; border { width: 1.5; color: device.chosen ? Theme.second : Theme.soft } Rectangle { anchors.centerIn: parent; width: device.chosen ? 6 : 0; height: width; radius: 3; color: Theme.second; Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutBack } } } }
        Label { x: 36; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; text: root.title(device.modelData); size: 13; strong: device.chosen }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: device.picked() }
    }

    Card {
        Slider { width: parent.width; icon: Audio.muted ? Icons.muted : Icons.sound; value: Audio.volume / Audio.most; said: Math.round(Audio.volume * 100); dim: Audio.muted; onMoved: value => Audio.set(value * Audio.most); onIconTapped: if (Audio.sink) Audio.sink.muted = !Audio.sink.muted }
        Repeater { model: ScriptModel { values: root.outputs } Device { chosen: Pipewire.defaultAudioSink === modelData; onPicked: Pipewire.preferredDefaultAudioSink = modelData } }
        Label { visible: !root.outputs.length; x: 10; text: "No output devices"; size: 13; color: Theme.soft }
    }
    Card {
        Slider { width: parent.width; icon: Audio.micMuted ? Icons.micOff : Icons.mic; value: Math.min(1, Audio.source?.volume ?? 0); dim: Audio.micMuted; onMoved: value => { if (Audio.source) Audio.source.volume = value; } onIconTapped: if (Audio.source) Audio.source.muted = !Audio.source.muted }
        Repeater { model: ScriptModel { values: root.inputs } Device { chosen: Pipewire.defaultAudioSource === modelData; onPicked: Pipewire.preferredDefaultAudioSource = modelData } }
        Label { visible: !root.inputs.length; x: 10; text: "No input devices"; size: 13; color: Theme.soft }
    }
    Card {
        Label { visible: !root.apps.length; x: 8; height: 24; verticalAlignment: Text.AlignVCenter; text: "No apps playing audio"; size: 13; color: Theme.soft }
        Repeater {
            model: ScriptModel { values: root.apps }
            Column {
                id: app
                required property PwNode modelData
                readonly property string name: modelData.properties["application.name"] || root.title(modelData)
                width: parent.width
                spacing: 5
                Row {
                    x: 8
                    spacing: 8
                    IconImage { implicitSize: 18; source: Apps.icon(app.modelData.properties["application.process.binary"] || app.modelData.properties["application.icon-name"] || app.name); visible: String(source) !== "" }
                    Label { text: app.name; size: 13; strong: true }
                    Label { width: Math.min(implicitWidth, 200); text: app.modelData.properties["media.name"] ?? ""; size: 12; color: Theme.soft; anchors.verticalCenter: parent.verticalCenter }
                }
                Slider { width: parent.width; icon: app.modelData.audio?.muted ? Icons.muted : Icons.sound; dim: app.modelData.audio?.muted ?? false; value: Math.min(1, app.modelData.audio?.volume ?? 0); onMoved: value => app.modelData.audio.volume = value; onIconTapped: app.modelData.audio.muted = !app.modelData.audio.muted }
            }
        }
    }
}
