pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs

// What uses the camera, the microphone, the screen and your location right now, and which apps do.
Singleton {
    id: root
    function start(): void {}
    readonly property var kinds: [
        { kind: "camera", name: "Camera", icon: Icons.camera, color: "#3ddc84", setting: "dotCamera" }, { kind: "mic", name: "Microphone", icon: Icons.mic, color: "#ff9f2e", setting: "dotMic" },
        { kind: "screen", name: "Screen sharing", icon: Icons.screen, color: "#b18cff", setting: "dotScreen" }, { kind: "place", name: "Location", icon: Icons.place, color: "#4aa3ff", setting: "dotPlace" }
    ]
    readonly property var apps: ({ camera: [...filming, ...named(looking)], mic: named(hearing), screen: named(sharing), place: placed ? [{ name: "", entry: null }] : [] })
    readonly property var list: kinds.filter(k => Prefs.now[k.setting] && apps[k.kind].length).map(k => Object.assign({ apps: apps[k.kind].filter((a, i, all) => all.findIndex(b => b.name === a.name) === i) }, k))

    // ---- through PipeWire: who listens to a microphone, and not to what the speakers play, and who gets a video

    readonly property var links: Pipewire.linkGroups.values.filter(l => l.source && l.target)
    readonly property var hearing: links.filter(l => l.target.type === PwNodeType.AudioInStream && !l.source.isStream && !l.source.isSink && !/peak detect/i.test(l.target.description)).map(l => l.target)
    readonly property var sharing: links.filter(l => /desktop-portal|xdph/.test(l.source.name)).map(l => l.target)
    readonly property var looking: links.filter(l => /^(v4l2|libcamera)/.test(l.source.name)).map(l => l.target)
    PwObjectTracker { objects: [...root.hearing, ...root.sharing, ...root.looking] }
    function named(nodes: var): var { return nodes.map(n => who(n.properties["application.process.binary"] ?? "", n.properties["application.name"] ?? n.description ?? n.name)); }
    function who(program: string, name: string): var {
        const said = name.replace(/ input$/, "");
        let entry = null;
        // Reading the list first makes this run again once the apps have been found.
        if (DesktopEntries.applications.values.length) for (const n of [program, said, program.toLowerCase(), said.toLowerCase()]) entry = entry ?? Apps.entry(n);
        return { name: entry?.name || said || program, entry };
    }

    // ---- the camera, when an app opens it by itself, as browsers do. The kernel counts who has it open

    property var filming: []
    property string open: "0"
    onOpenChanged: if (Number(open)) scan.running = true; else filming = []
    Process {
        id: scan
        // PipeWire opens it for a moment to see what it can do.
        command: ["sh", "-c", 'sleep .4; find /proc/[0-9]*/fd -lname "/dev/video*" -printf "%h\\n" 2> /dev/null | sort -u | while read -r d; do p=${d%/fd}; case $(cat $p/comm) in pipewire*|wireplumber*) ;; *) basename "$(readlink $p/exe)" ;; esac; done']
        stdout: StdioCollector { onStreamFinished: root.filming = Number(root.open) ? text.trim().split("\n").filter(Boolean).map(p => root.who(p, p)) : [] }
    }
    FileView { id: count; path: "/sys/module/uvcvideo/refcnt"; printErrors: false; onLoaded: root.open = text().trim() }

    // ---- the location, through GeoClue. It ends by itself when nobody asks, and must not be started by this

    property bool placed: false
    property bool finds: false
    onFindsChanged: if (!finds) placed = false
    FileView { id: clue; path: "/sys/fs/cgroup/system.slice/geoclue.service/cgroup.procs"; printErrors: false; onLoaded: root.finds = true; onLoadFailed: root.finds = false }
    Process { id: ask; command: ["busctl", "--system", "--auto-start=no", "--timeout=2", "get-property", "org.freedesktop.GeoClue2", "/org/freedesktop/GeoClue2/Manager", "org.freedesktop.GeoClue2.Manager", "InUse"]; stdout: StdioCollector { onStreamFinished: root.placed = text.trim() === "b true" } }
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: Prefs.now.dotCamera; onTriggered: count.reload() }
    Timer { interval: root.finds ? 2000 : 8000; repeat: true; triggeredOnStart: true; running: Prefs.now.dotPlace; onTriggered: { clue.reload(); if (root.finds) ask.running = true; } }
}
