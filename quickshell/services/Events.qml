pragma Singleton

import QtQuick
import Quickshell
import qs

// Runs your own scripts when something happens (bin/on-event). Settings, Startup & session adds them. Locking and unlocking are
// told by hypr/scripts/lock, which works without this shell.
Singleton {
    readonly property var kinds: [
        { name: "Preset", folder: "preset", gives: "Its name" }, { name: "Wallpaper", folder: "wallpaper", gives: "The file" }, { name: "Colors", folder: "colors", gives: "Background, text and accent" },
        { name: "Lock", folder: "lock", gives: "" }, { name: "Unlock", folder: "unlock", gives: "" }, { name: "Plugged in", folder: "plugged", gives: "The charge" }, { name: "Unplugged", folder: "unplugged", gives: "The charge" },
        { name: "Low battery", folder: "battery-low", gives: "The charge" }, { name: "Network", folder: "network", gives: "Its name" }, { name: "Mode", folder: "mode", gives: "Its name, or nothing when it ends" }
    ]
    function start(): void {}
    function tell(folder: string, ...words): void { if (Ui.settled) Quickshell.execDetached([Quickshell.shellPath("../bin/on-event"), folder, ...words.map(String)]); }

    Connections { target: Power; function onPluggedChanged(): void { if (Power.present) tell(Power.plugged ? "plugged" : "unplugged", Power.percent); } function onLowChanged(): void { if (Power.low) tell("battery-low", Power.percent); } }
    Connections { target: Paper; function onHung(): void { tell("wallpaper", Paper.now); } }
    readonly property string network: Net.main?.connection ?? ""
    onNetworkChanged: if (network) tell("network", network)
}
