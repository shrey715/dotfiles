import QtQuick
import qs

Text {
    property int size: 14
    property bool strong: false
    // Starts with a number and has no words: 144 Hz, 14:30, 1.2 MB/s
    property bool value: /^[^A-Za-z\u00c0-\u1fff\u3040-\ud7ff]*\d/.test(text) && !/[A-Za-z\u00c0-\u1fff\u3040-\ud7ff]{4}/.test(text)
    color: Theme.ink
    elide: Text.ElideRight
    textFormat: Text.PlainText
    // Its digits are all as wide, so a number that changes stays where it is.
    font { family: Theme.font; pixelSize: size; weight: strong ? Font.DemiBold : Font.Normal; features: value ? ({ tnum: 1 }) : ({}) }
}
