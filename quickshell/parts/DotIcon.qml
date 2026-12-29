import QtQuick
import qs

// One of our icons, drawn in dots that sit on whole pixels.
Halftone {
    property string path
    property int pitch: 3
    cells: 15
    width: cells * pitch
    height: width
    round: false
    sharp: 1
    color: scheme.ink
    off: "transparent"
    picture: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="1 1 18 18" width="160" height="160"><rect x="1" y="1" width="18" height="18" fill="#000"/><path d="' + path + '" fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>')
}
