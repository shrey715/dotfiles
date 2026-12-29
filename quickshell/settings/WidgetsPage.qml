import QtQuick
import qs
import qs.parts
import qs.services

// The tiles on the desktop, how the large clock looks, and what the quote is about.
Column {
    spacing: 22
    Group {
        Line { name: "Tiles"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Arrange"; icon: Icons.sliders; onTapped: { Prefs.shown = false; Ui.arrange("desktop", ""); } } }
        Level { name: "Size"; setting: "deskSize"; low: 0.6; high: 1.3; step: 0.05 }
        Level { name: "Opacity"; setting: "deskGlass"; low: 0; high: 1; step: 0.05 }
    }
    Group {
        title: "Large clock"
        Line { name: "Background"; Flip { setting: "heroBack" } }
        Line { visible: !Prefs.now.heroBack; name: "Color"; Choice { setting: "heroInk"; values: [{ text: "Automatic", value: "auto" }, { text: "Light", value: "light" }, { text: "Dark", value: "dark" }] } }
    }
    Group {
        title: "Quotes"
        Line { name: "New quote"; Choice { setting: "quoteEvery"; values: [{ text: "Daily", value: 0 }, { text: "Every 6 h", value: 360 }, { text: "Hourly", value: 60 }] } }
        Line { name: "Topic"; Choice { setting: "quoteKind"; values: [{ text: "Any", value: "" }, { text: "Wisdom", value: "wisdom" }, { text: "Success", value: "success" }, { text: "Humor", value: "humor" }, { text: "Life", value: "life" }, { text: "Art", value: "art" }] } }
        Line { name: "API Ninjas key"; Secret { anchors.verticalCenter: parent.verticalCenter; width: 260; hint: Quotes.keyed ? "Saved" : "Paste it here"; onAccepted: text => Quotes.keep(text) } }
    }
}
