import QtQuick
import qs
import qs.services

// A title in dots, 20 or 30 high, or in plain letters.
Text {
    property int size: 20
    readonly property bool dotted: Prefs.now.titles === "dots"
    color: Theme.ink
    elide: Text.ElideRight
    textFormat: Text.PlainText
    renderType: dotted ? Text.CurveRendering : Text.QtRendering     // the others give small dots a colored edge
    font { family: dotted ? Theme.dots : Theme.font; pixelSize: dotted ? size : Math.round(size * 0.85); capitalization: dotted ? Font.AllUppercase : Font.MixedCase; weight: !dotted ? Font.DemiBold : Theme.dots === "Doto" ? Font.Black : Font.Normal }
}
