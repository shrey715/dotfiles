pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.overview
import qs.parts
import qs.services

// Everything that makes up the look, under one name: colors, corners, widgets and the wallpaper. A click puts one on.
Column {
    id: root
    spacing: 34
    Component.onCompleted: Walls.refresh()
    readonly property var used: Flavors.find(Flavors.active)
    property string naming: ""        // new or rename, while a name is typed
    function name(what: string): void { naming = what; field.text = what === "rename" ? Flavors.active : ""; field.input.forceActiveFocus(); field.input.selectAll(); }
    function named(text: string): void {
        if (text.trim()) { if (naming === "rename") Flavors.rename(used, text); else Flavors.saveAs(text); }
        naming = "";
    }

    Group {
        gap: 12
        Grid {
            id: grid
            width: parent.width
            columns: 2
            spacing: 12
            Repeater {
                model: ScriptModel { values: Flavors.list.map(p => { const look = Flavors.look(p); return { name: p.name, file: Flavors.picture(look), look: Flavors.full(look.values) }; }); objectProp: "name" }
                Item {
                    id: card
                    required property var modelData
                    // Not a copy that went through the list: its values would be in another order, and count as edited.
                    readonly property var preset: Flavors.find(modelData.name)
                    readonly property bool on: Flavors.active === modelData.name
                    readonly property string note: on ? Flavors.edited ? "In use, edited" : "In use" : modelData.name in Flavors.drafts ? "Edited" : ""
                    width: (grid.width - 12) / 2
                    height: width * 9 / 16 + 34
                    ClippingRectangle {
                        id: frame
                        width: parent.width
                        height: width * 9 / 16
                        radius: Theme.r(18)
                        color: Theme.raised
                        Image { anchors.fill: parent; source: "file://" + (card.modelData.file || Paper.now); sourceSize: Qt.size(720, 0); fillMode: Image.PreserveAspectCrop; asynchronous: true; opacity: status === Image.Ready ? 1 : 0; Fade on opacity { come: 200 } }
                        FlavorCard { anchors { left: parent.left; bottom: parent.bottom; margins: 14 } transformOrigin: Item.BottomLeft; scale: 0.72; look: card.modelData.look; wide: true }
                    }
                    Rectangle { anchors { fill: frame; margins: -4 } radius: Theme.r(22); color: "transparent"; border { width: 2; color: Theme.second } opacity: card.on ? 1 : 0; Fade on opacity {} }
                    Label { id: called; x: 4; y: frame.height + 10; width: Math.min(implicitWidth, parent.width - noted.width - 20); text: card.modelData.name; strong: true }
                    Label { id: noted; anchors { right: parent.right; rightMargin: 4 } y: frame.height + 11; text: card.note; size: 12; color: Theme.soft }
                    scale: press.pressed ? 0.98 : 1
                    Glide on scale { time: 0.14 }
                    Button {
                        anchors { right: frame.right; top: frame.top; margins: 10 }
                        size: 28
                        icon: Icons.close
                        opacity: over.hovered && Flavors.list.length > 1 ? 1 : 0
                        visible: opacity > 0
                        onTapped: Flavors.drop(card.preset)
                        Fade on opacity {}
                    }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: if (!card.on) Flavors.use(card.preset) }
                }
            }
        }
        Item {
            width: parent.width
            height: 40
            Row {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.naming
                spacing: 6
                Pick { visible: root.used !== null && Flavors.edited; text: "Save changes"; main: true; onTapped: Flavors.save() }
                Pick { visible: root.used !== null && Flavors.edited; text: "Undo changes"; icon: Icons.undo; onTapped: Flavors.undo() }
                Pick { text: "Save as new"; icon: Icons.plus; onTapped: root.name("new") }
                Pick { visible: root.used !== null; text: "Rename"; icon: Icons.pen; onTapped: root.name("rename") }
                Pick { text: "Gallery"; icon: Icons.picture; onTapped: { Prefs.shown = false; Ui.browse(1); } }
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.naming !== ""
                spacing: 6
                Field { id: field; width: 260; height: 34; hint: root.naming === "rename" ? "New name" : "Name of the new preset"; input.Keys.onEscapePressed: root.named(""); onAccepted: root.named(text) }
                Pick { anchors.verticalCenter: parent.verticalCenter; text: root.naming === "rename" ? "Rename" : "Save"; main: true; onTapped: root.named(field.text) }
                Pick { anchors.verticalCenter: parent.verticalCenter; text: "Cancel"; onTapped: root.named("") }
            }
        }
    }
    Group {
        title: "Apply from presets"
        Flow {
            x: 6
            width: parent.width - 12
            height: implicitHeight + 6
            spacing: 6
            Repeater {
                model: Flavors.parts
                Pick { required property var modelData; text: modelData.name; on: Flavors.has(modelData.id); onTapped: Prefs.set("presetParts", Flavors.parts.map(p => p.id).filter(p => p === modelData.id ? !on : Flavors.has(p))) }
            }
        }
    }
    Group {
        Line { name: "Presets file"; note: Flavors.broken; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Edit"; icon: Icons.pen; onTapped: Flavors.edit() } }
        Line { name: "Built-in presets"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Restore"; icon: Icons.again; onTapped: Flavors.restore() } }
    }
}
