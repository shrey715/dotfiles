pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// How round or square everything is, all of it at once or each kind of thing by itself, and whether it is outlined
Column {
    id: root
    spacing: 34
    function set(a: real, b: real, c: real, d: real, corner: int): var { return { round: a, roundButtons: b, roundRows: c, roundPictures: d, corner }; }
    readonly property var sets: [["Square", set(0, 0, 0, 0, 0)], ["Slight", set(0.35, 0.4, 0.25, 0.2, 5)], ["Mixed", set(0.75, 1, 0.4, 0.3, 10)], ["Round", set(1.1, 1, 1, 0.9, 16)]]
    // A window in small, with the corners of that choice
    component Small: Item {
        id: small
        property var v
        width: 132; height: 70
        Rectangle {
            anchors.fill: parent
            radius: small.v.corner * 0.6
            color: Theme.ground
            Rectangle { x: 8; y: 9; width: 34; height: 8; radius: 8 * small.v.roundRows * 0.5; color: Theme.picked }
            Rectangle { x: 8; y: 22; width: 26; height: 4; radius: 2 * Math.min(1, small.v.roundRows); color: Theme.mix(0.36) }
            Rectangle { x: 8; y: 31; width: 30; height: 4; radius: 2 * Math.min(1, small.v.roundRows); color: Theme.mix(0.36) }
            Rectangle { x: 50; y: 9; width: 74; height: 52; radius: 12 * small.v.round; color: Theme.card; border { width: 1; color: Theme.raised } }
            Rectangle { x: 57; y: 16; width: 26; height: 22; radius: 9 * small.v.roundPictures; color: Theme.mix(0.55) }
            Rectangle { x: 89; y: 18; width: 27; height: 4; radius: 2 * small.v.roundButtons; color: Theme.mix(0.5) }
            Rectangle { x: 89; y: 45; width: 28; height: 10; radius: 5 * small.v.roundButtons; color: Theme.accent }
            Rectangle { x: 57; y: 45; width: 26; height: 10; radius: 5 * small.v.roundButtons; color: Theme.raised }
        }
    }
    Component { id: a; Small { v: root.sets[0][1] } }
    Component { id: b; Small { v: root.sets[1][1] } }
    Component { id: c; Small { v: root.sets[2][1] } }
    Component { id: d; Small { v: root.sets[3][1] } }
    Samples { values: root.sets.map((s, i) => ({ text: s[0], draw: [a, b, c, d][i], on: Object.keys(s[1]).every(k => Prefs.now[k] === s[1][k]), run: () => Prefs.change(s[1]) })) }
    Group {
        title: "Each by itself"
        Level { name: "Panels"; setting: "round"; high: 1.4; step: 0.05; shown: Math.round(Prefs.now.round * 100); unit: " %" }
        Level { name: "Buttons"; setting: "roundButtons"; step: 0.05; shown: Math.round(Prefs.now.roundButtons * 100); unit: " %" }
        Level { name: "Lists"; setting: "roundRows"; high: 1.4; step: 0.05; shown: Math.round(Prefs.now.roundRows * 100); unit: " %" }
        Level { name: "Pictures"; setting: "roundPictures"; high: 1.4; step: 0.05; shown: Math.round(Prefs.now.roundPictures * 100); unit: " %" }
        Level { name: "Windows"; setting: "corner"; high: 30; note: "The corners of every app"; unit: " px" }
    }
    Group {
        title: "Outlines"
        Line { name: "Outlines"; setting: "hair"; Switch { anchors.verticalCenter: parent.verticalCenter; on: Prefs.now.hair > 0; onToggled: Prefs.set("hair", on ? 0 : 1) } }
        Level { visible: Prefs.now.hair > 0; name: "Thickness"; setting: "hair"; low: 0.5; high: 2; step: 0.25; unit: " px" }
        Line {
            id: edge
            visible: Prefs.now.hair > 0
            name: "Color"
            setting: "lineTone"
            readonly property bool own: Prefs.now.lineTone.startsWith("#")
            Pick { anchors.verticalCenter: parent.verticalCenter; text: "Text"; on: Prefs.now.lineTone === ""; onClicked: Prefs.set("lineTone", "") }
            Pick { anchors.verticalCenter: parent.verticalCenter; text: "Accent"; on: Prefs.now.lineTone === "accent"; onClicked: Prefs.set("lineTone", "accent") }
            Pick { anchors.verticalCenter: parent.verticalCenter; text: "Custom"; on: edge.own; onClicked: if (!edge.own) Prefs.set("lineTone", Tones.outline(Prefs.now)) }
        }
        Line {
            visible: Prefs.now.hair > 0 && edge.own
            name: "Custom color"
            Button { anchors.verticalCenter: parent.verticalCenter; size: 32; icon.name: Icons.drop; onClicked: Dropper.pick(c => Prefs.set("lineTone", c)) }
            Field {
                id: field
                code: true
                anchors.verticalCenter: parent.verticalCenter
                width: 130
                text: Prefs.now.lineTone
                onTextChanged: if (activeFocus && /^#[0-9a-f]{6}$/i.test(text)) Prefs.set("lineTone", text.toLowerCase())
                Connections { target: Prefs; function onNowChanged(): void { if (!field.activeFocus) field.text = Prefs.now.lineTone; } }
            }
        }
    }
    Pick { text: "Save in a preset"; icon.name: Icons.sliders; onClicked: Prefs.visit("Presets") }
}
