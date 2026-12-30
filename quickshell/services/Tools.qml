pragma Singleton

import Quickshell
import qs

// Parts of this desktop that the launcher finds by name, next to apps and settings.
Singleton {
    readonly property var list: [
        { name: "Settings", words: "preferences options control", icon: Icons.cog, run: () => Prefs.shown = true },
        { name: "Commands", words: "alias shortcut script", icon: Icons.prompt, run: () => Commands.shown = true },
        { name: "Dashboard", words: "overview glance weather system network music", icon: Icons.grid, run: () => Ui.toggle("board", "") },
        { name: "Arrange desktop and top bar", words: "widgets tiles customize edit layout move", icon: Icons.sliders, run: () => Ui.arrange("desktop", "") },
        { name: "Auto-hide top bar", words: "show hide notch", icon: Icons.up, note: Hide.on ? "On" : "", run: () => Hide.flip() },
        { name: "System monitor", words: "task manager processes apps kill end processor memory temperature", icon: Icons.pulse, run: () => Load.shown = true },
        { name: "File shelf", words: "drop keep files drag tray send phone", icon: Icons.folder, run: () => Ui.toggle("shelf", "") },
        { name: "Emoji and symbols", words: "smiley emoticon kaomoji character sign arrow", icon: Icons.face, run: () => Ui.toggle("symbols", "") },
        { name: "Timers and alarms", words: "clock countdown stopwatch world time zone", icon: Icons.hourglass, run: () => { Ui.side = 1; Ui.toggle("hub", ""); } },
        { name: "Screenshot", words: "capture picture area window snip annotate draw", icon: Icons.picture, run: () => Shot.start() },
        { name: "Record screen", words: "video capture film screencast", icon: Icons.film, note: Record.on ? "On" : "", run: () => Shot.film() },
        { name: "Wallpapers and presets", words: "background look theme picker change colors", icon: Icons.picture, run: () => Ui.toggle("walls", "") },
        { name: "Color picker", words: "colour dropper pipette hex eyedropper", icon: Icons.drop, run: () => Dropper.copy() },
        { name: "Screen time", words: "usage hours apps", icon: Icons.hourglass, run: () => Prefs.visit("Screen time") },
        { name: "New note", words: "sticky memo desktop", icon: Icons.page, run: () => Notes.add("", -1, -1, Ui.here) },
        { name: "Game mode", words: "play performance fps", icon: Icons.pad, note: Game.on ? "On" : "", run: () => Game.toggle() },
        ...Moods.list.map(m => ({ name: m.name, words: "mode focus", icon: Icons[m.icon] ?? Icons.sliders, note: Moods.active === m.id ? "Mode, on" : "Mode", run: () => Moods.toggle(m.id) }))
    ]
}
