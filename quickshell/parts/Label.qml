import QtQuick
import qs

Text {
    property int size: 14
    property bool strong: false
    color: Theme.ink
    elide: Text.ElideRight
    textFormat: Text.PlainText
    font { family: Theme.font; pixelSize: size; weight: strong ? Font.DemiBold : Font.Normal }
}
