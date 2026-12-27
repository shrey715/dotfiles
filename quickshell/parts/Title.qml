import QtQuick
import qs

// A title in dots, 20 or 30 high.
Text {
    property int size: 20
    color: Theme.ink
    elide: Text.ElideRight
    textFormat: Text.PlainText
    renderType: Text.CurveRendering     // the others give small dots a colored edge
    font { family: Theme.dots; pixelSize: size; capitalization: Font.AllUppercase; weight: Theme.dots === "Doto" ? Font.Black : Font.Normal }
}
