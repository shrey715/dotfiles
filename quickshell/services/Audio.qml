pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs

Singleton {
    id: root
    readonly property PwNodeAudio sink: Pipewire.defaultAudioSink?.audio ?? null
    readonly property PwNodeAudio source: Pipewire.defaultAudioSource?.audio ?? null
    readonly property real most: Math.max(1, Math.min(1.5, Prefs.now.soundMost / 100))   // louder than 1 distorts, and only if you allow it
    // One speaker can be quieter than the other, so the loudest is what counts.
    function top(list: var): real { let most = 0; for (let i = 0; i < (list?.length ?? 0); i++) most = Math.max(most, list[i]); return most; }
    readonly property real loudest: top(sink?.volumes)
    readonly property real volume: Math.min(most, loudest)
    property var shape: []         // how loud each is next to the loudest. Kept for when all are at 0
    onSinkChanged: shape = []
    function put(value: real): void {
        const now = [];
        for (let i = 0; i < sink.volumes.length; i++) now.push(loudest > 0 ? sink.volumes[i] / loudest : shape.length === sink.volumes.length ? shape[i] : 1);
        shape = now;
        sink.volumes = now.map(v => v * value);
    }
    readonly property bool muted: sink?.muted ?? true
    readonly property bool micMuted: source?.muted ?? true

    onMostChanged: if (sink && loudest > most) put(most)

    function set(value: real): void {
        if (!sink) return;
        sink.muted = false;
        put(Math.max(0, Math.min(most, value)));
    }
    function tell(): void { if (Ui.settled) Ui.show({ kind: "level", icon: muted ? Icons.muted : Icons.sound, value: muted ? 0 : volume, most, dim: muted }, 1400); }

    function step(by: int): void { set(volume + by * Prefs.now.soundStep / 100); }
    // How much further to the left (-1) or right (1)
    readonly property bool two: (sink?.volumes.length ?? 0) === 2
    readonly property real side: two ? loudest > 0 ? (sink.volumes[1] - sink.volumes[0]) / loudest : shape.length === 2 ? shape[1] - shape[0] : 0 : 0
    function lean(to: real): void { if (!two) return; shape = [Math.min(1, 1 - to), Math.min(1, 1 + to)]; sink.volumes = shape.map(v => v * loudest); }
    // A short sound, if you want that kind.
    function play(sound: string, setting: string): void { if (!setting || Prefs.now[setting] === true) Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/" + sound + ".oga"]); }
    Timer { id: blip; interval: 160; onTriggered: root.play("audio-volume-change", "soundVolume") }
    // Push to talk: quiet until the key is held (hypr/after.lua).
    readonly property bool talking: Prefs.now.talkKey !== ""
    onTalkingChanged: if (source) source.muted = talking
    onSourceChanged: if (talking && source) source.muted = true
    function talk(on: bool): void { if (talking && source) source.muted = !on; }

    onVolumeChanged: { tell(); if (Ui.settled) blip.restart(); }
    onMutedChanged: tell()
    onMicMutedChanged: if (Ui.settled) Ui.show({ kind: "words", icon: micMuted ? Icons.micOff : Icons.mic, text: micMuted ? "Microphone off" : "Microphone on" }, 1600)

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
}
