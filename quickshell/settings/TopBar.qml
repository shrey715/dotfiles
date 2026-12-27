import QtQuick
import qs
import qs.parts
import qs.services

Column {
    spacing: 22
    Group {
        Line { name: "Pieces"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Arrange"; icon: Icons.sliders; onTapped: { Prefs.shown = false; Ui.arrange("bar", ""); } } }
        Level { name: "Height"; setting: "barHeight"; low: 28; high: 48; step: 2 }
        Level { name: "Opacity"; setting: "barGlass"; low: 0; high: 1; step: 0.05 }
        Line { name: "Hide on empty desktop"; Flip { setting: "barTuck" } }
    }
    Group {
        title: "Clock"
        Line { name: "Date"; Choice { setting: "barDate"; values: [{ text: "None", value: "" }, { text: Qt.formatDate(new Date(), "ddd d"), value: "ddd d" }, { text: Qt.formatDate(new Date(), "d MMM"), value: "d MMM" }, { text: Qt.formatDate(new Date(), "ddd d MMM"), value: "ddd d MMM" }] } }
        Line { name: "Seconds"; Flip { setting: "barSeconds" } }
        Line { name: "24-hour clock"; Flip { setting: "clock24" } }
    }
}
