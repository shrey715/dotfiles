import QtQuick
import QtMultimedia
import qs
import qs.parts

// Videos and music. A click pauses, and the line below goes to another part.
Item {
    id: root
    property var sheet
    readonly property bool sound: sheet?.kind === "sound"
    readonly property var tags: player.metaData
    readonly property size whole: Qt.size(view.sourceRect.width, view.sourceRect.height)
    readonly property real part: whole.width > 0 ? Math.min(1, sheet.most.width / whole.width, (sheet.most.height - 48) / whole.height) : 1
    readonly property size wanted: sound ? Qt.size(420, 118) : whole.width > 0 ? Qt.size(Math.round(whole.width * part), Math.round(whole.height * part) + 48) : Qt.size(0, 0)
    readonly property int low: 100
    readonly property string said: sound ? [tags.stringValue(MediaMetaData.ContributingArtist) || tags.stringValue(MediaMetaData.AlbumArtist), tags.stringValue(MediaMetaData.Title)].filter(Boolean).join(" – ") : whole.width > 0 ? whole.width + " × " + whole.height : ""
    function stop(): void { player.stop(); }
    function key(event: var): void { if (event.key === Qt.Key_K || event.key === Qt.Key_P) toggle(); else if (event.key === Qt.Key_M) out.muted = !out.muted; }
    function toggle(): void { if (player.playing) player.pause(); else { if (player.position >= player.duration - 50) player.position = 0; player.play(); } }
    function words(ms: real): string { const s = Math.max(0, Math.floor(ms / 1000)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }
    MediaPlayer {
        id: player
        source: root.sheet?.url ?? ""
        audioOutput: AudioOutput { id: out }
        videoOutput: view
        autoPlay: true
        onErrorOccurred: if (root.sheet) root.sheet.kind = "other"
    }
    VideoOutput { id: view; visible: !root.sound; width: parent.width; height: parent.height - 48; TapHandler { onTapped: root.toggle() } }
    Icon { visible: root.sound; x: 22; y: 20; size: 34; path: Icons.note }
    Columns { visible: root.sound; x: 80; y: 22; columns: Math.floor((parent.width - 100) / 9); rows: 5; pitch: 9; dot: 5; values: Array.from({ length: columns }, (_, i) => i / columns < (player.position / Math.max(1, player.duration)) ? 0.25 + 0.75 * Math.abs(Math.sin(i * 1.7) * Math.cos(i * 0.6)) : 0.12) }
    Item {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 48
        Button { id: play; x: 8; anchors.verticalCenter: parent.verticalCenter; size: 32; icon.name: player.playing ? Icons.pause : Icons.play; filled: true; onClicked: root.toggle() }
        Label { id: now; anchors { left: play.right; leftMargin: 12; verticalCenter: parent.verticalCenter } text: root.words(player.position); size: 12; color: Theme.soft }
        DotBar { id: line; anchors { left: now.right; leftMargin: 14; verticalCenter: parent.verticalCenter } columns: Math.max(1, Math.floor((parent.width - x - 120) / pitch)); rows: 2; pitch: 7; dot: 4; value: player.position / Math.max(1, player.duration) }
        MouseArea { x: line.x; width: line.columns * line.pitch; height: parent.height; cursorShape: Qt.PointingHandCursor; function to(m: var): void { player.position = Math.max(0, Math.min(1, m.x / width)) * player.duration; } onPressed: m => to(m); onPositionChanged: m => to(m) }
        Label { anchors { right: mute.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: root.words(player.duration); size: 12; color: Theme.soft }
        Button { id: mute; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } size: 32; icon.name: out.muted ? Icons.muted : Icons.sound; onClicked: out.muted = !out.muted }
    }
}
