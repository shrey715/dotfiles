import QtQuick
import qs
import qs.parts
import qs.services

// The tiles on the desktop, and what the quote is about. The colors of each are in its menu, with a right click.
Column {
    spacing: 34
    Group {
        Line { name: "Tiles"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Arrange"; icon.name: Icons.sliders; onClicked: { Prefs.shown = false; Ui.arrange("desktop", ""); } } }
        Level { name: "Size"; setting: "deskSize"; low: 0.6; high: 1.3; step: 0.05 }
        Level { name: "Opacity"; setting: "deskGlass"; low: 0; high: 1; step: 0.05 }
        Line { name: "Background"; Choice { setting: "deskFill"; values: [{ text: "Theme", value: "" }, { text: "Dark", value: "dark" }, { text: "Light", value: "light" }, { text: "Accent", value: "accent" }, { text: "None", value: "none" }] } }
    }
    OwnFiles {
        title: "Your widgets"
        folder: "widgets"
        hint: "Name of a new widget"
        used: name => Tiles.list.some(t => t.kind === "my/" + name)
        turn: (name, on) => { if (on) Tiles.add("my/" + name, 0, 0); else Tiles.drop("my/" + name); }
        onBegun: name => fresh.name = name
        // It can be added once its file is there.
        property QtObject fresh: QtObject { id: fresh; property string name: ""; readonly property bool there: name !== "" && "my/" + name in Tiles.kinds; onThereChanged: if (there) { const n = name; Qt.callLater(() => { Tiles.add("my/" + n, 0, 0); fresh.name = ""; }); } }
    }
    OwnFiles {
        title: "Your wallpaper overlays"
        folder: "overlays"
        hint: "Name of a new overlay"
        used: name => Prefs.now.marks === "my/" + name
        turn: (name, on) => Prefs.set("marks", on ? "my/" + name : "none")
        onBegun: name => Prefs.set("marks", "my/" + name)
    }
    Group {
        title: "Quotes"
        Line { name: "New quote"; Choice { setting: "quoteEvery"; values: [{ text: "Daily", value: 0 }, { text: "Every 6 h", value: 360 }, { text: "Hourly", value: 60 }] } }
        Line { name: "Topic"; Choice { setting: "quoteKind"; values: [{ text: "Any", value: "" }, { text: "Wisdom", value: "wisdom" }, { text: "Success", value: "success" }, { text: "Humor", value: "humor" }, { text: "Life", value: "life" }, { text: "Art", value: "art" }] } }
        Line { name: "API Ninjas key"; Secret { anchors.verticalCenter: parent.verticalCenter; width: 260; placeholderText: Quotes.keyed ? "Saved" : "Paste it here"; onGiven: text => Quotes.keep(text) } }
    }
}
