import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

Column {
    spacing: 34
    Group {
        title: "Vision"
        Line { name: "Zoom"; Label { anchors.verticalCenter: parent.verticalCenter; text: "Super Ctrl  =  −  0"; size: 13; color: Theme.soft } }
        Line { name: "Color filter"; Choice { setting: "filter"; values: [{ text: "Off", value: "" }, { text: "Grayscale", value: "gray" }, { text: "Inverted", value: "invert" }] } }
        Line { name: "Color correction"; Choice { setting: "filter"; values: [{ text: "Off", value: "" }, { text: "Protanopia", value: "protan" }, { text: "Deuteranopia", value: "deutan" }, { text: "Tritanopia", value: "tritan" }] } }
        Line { name: "Animations"; Choice { setting: "pace"; values: [{ text: "Off", value: 0 }, { text: "On", value: 1 }] } }
        Line { name: "Text size"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Fonts"; icon.name: Icons.letter; onClicked: Prefs.visit("Fonts") } }
        Line { name: "Cursor size"; Choice { setting: "cursorSize"; values: [{ text: "Medium", value: 24 }, { text: "Large", value: 32 }, { text: "Extra large", value: 48 }] } }
    }
    Group {
        title: "Typing"
        Line { name: "Key repeat delay"; Choice { setting: "keyDelay"; values: [{ text: "Short", value: 300 }, { text: "Normal", value: 600 }, { text: "Long", value: 1000 }] } }
    }
}
