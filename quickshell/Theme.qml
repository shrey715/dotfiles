pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Every color, size and font of the shell. Black, white and one red, unless you chose others.
Singleton {
    // Three colors make all the others. The Colors page of Settings changes them.
    property color ground: Prefs.now.ground   // notches and dock
    property color ink: Prefs.now.ink
    property color second: Prefs.now.tint     // what is new, or today
    // Other colors come in with a fade, and everything made of these three with them. Not at the start.
    component Turn: Behavior { enabled: Ui.settled && Theme.pace > 0; ColorAnimation { duration: Theme.t(340); easing.type: Easing.InOutCubic } }
    Turn on ground {}
    Turn on ink {}
    Turn on second {}
    readonly property color card: mix(0.078 * Prefs.now.depth)           // panels inside them
    readonly property color raised: mix(0.155 * (0.4 + 0.6 * Prefs.now.depth))         // buttons and tracks
    readonly property color soft: mix(0.64)            // second line of text
    readonly property color accent: Prefs.now.fillOn ? second : ink    // whatever is on
    readonly property color upon: over(accent)                     // what is written on that
    readonly property color chosen: Qt.tint(raised, Qt.alpha(second, 0.3))       // one of a few choices
    readonly property color picked: Qt.tint(raised, Qt.alpha(second, 0.13))      // what is chosen in a list, or where you are
    // What gives a preset its character, besides the colors (services/Flavors.qml)
    readonly property bool light: ground.hslLightness > ink.hslLightness
    readonly property color pale: light ? ground : ink                 // the lighter of the two, and the darker
    readonly property color deep: light ? ink : ground
    function weight(c: color): real { return c.r * 0.3 + c.g * 0.59 + c.b * 0.11; }      // how light it looks, from 0 to 1
    function over(c: color): color { return weight(c) > 0.55 ? deep : pale; }            // what can be read on it
    readonly property bool thin: Prefs.now.digits === "thin"           // numbers in thin letters, not in dots
    readonly property real hair: Prefs.now.hair                        // the outline of cards, tiles and notches
    // By the text, by the accent, or a color of its own
    readonly property color line: Prefs.now.lineTone === "accent" ? Qt.alpha(Tones.between(ground, second), 0.75) : Prefs.now.lineTone ? Qt.alpha(Prefs.now.lineTone, 0.75) : mix(0.24)
    // Shape says what a thing is: panels, what you press, rows of a list and pictures. Each can be rounder or squarer (settings/Shape.qml).
    function r(n: real): real { return Math.round(n * Prefs.now.round); }
    function knob(high: real): real { return Math.round(high / 2 * Math.min(1, Prefs.now.roundButtons)); }
    function row(n: real): real { return Math.round(n * Prefs.now.roundRows); }
    function pic(n: real): real { return Math.round(n * Prefs.now.roundPictures); }
    readonly property color alert: light ? "#cf2a24" : "#ff5148"        // only for what went wrong or can't be undone
    function mix(part: real): color { return Qt.rgba(ground.r + (ink.r - ground.r) * part, ground.g + (ink.g - ground.g) * part, ground.b + (ink.b - ground.b) * part, 1); }

    // The first of each that is installed. Ndot's dots are a tenth of its size, so it is sharp at 20 and 30.
    readonly property string font: pick([Prefs.now.shellFont, "IBM Plex Sans", "Inter", "Inter Variable", "JetBrainsMono Nerd Font"])
    readonly property string mono: "JetBrainsMono Nerd Font"       // keys and code
    readonly property string dots: pick(["Ndot 57", "Doto"])       // titles
    function pick(names: list<string>): string { const all = Qt.fontFamilies(); return names.find(n => all.includes(n)) ?? names[names.length - 1]; }

    readonly property int bar: Prefs.now.barHeight      // height of a closed notch
    readonly property int ear: 14      // the curve where a notch meets the edge
    readonly property int edge: 26     // from the side of the screen to the first notch
    readonly property int pad: 14
    readonly property int gap: 10
    readonly property int panel: 372   // width of what is inside an open notch
    readonly property int round: r(20)

    // Whether something is in a window of its own, like that of any app, and not in a panel
    function windowed(item: Item): bool { const w = item?.QsWindow?.window; return !!w && "maximized" in w; }
    // The pointer over what can be pressed. Windows of apps keep the arrow, and the hand there is for links.
    function hand(item: Item): int { return windowed(item) ? Qt.ArrowCursor : Qt.PointingHandCursor; }

    // How long a fade takes. What moves is a spring (parts/Glide.qml). Settings makes all of it slower or faster, or stops it.
    readonly property real pace: Prefs.now.pace
    // Whether one of them may move: the list in Settings, Animations
    function moves(what: string): bool { return pace > 0 && !Prefs.now.animOff.includes(what); }
    function t(ms: real): int { return Math.round(ms * pace); }
    readonly property int quick: t(90)
    readonly property int fast: t(140)
}
