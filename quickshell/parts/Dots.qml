pragma ComponentBehavior: Bound

import QtQuick
import qs

// Text on a board of dots. Letters are seven rows of five; one character is one row, in base 32.
Row {
    id: root
    property string text
    property int pitch: 6
    property bool dotted: false        // even where numbers are thin
    readonly property bool thin: Theme.thin && !dotted
    property real dot: 4
    property real unlit: 0.12          // how much of the dots that are off can be seen
    property color color: Theme.ink
    property color colon: color
    property bool rolls: false         // hours and minutes roll to the next. Not the seconds: something that never rests costs power.

    readonly property var letters: ({
        A: "EHHVHHH", B: "UHHUHHU", C: "EHGGGHE", D: "SIHHHIS", E: "VGGUGGV", F: "VGGUGGG", G: "EHGNHHF", H: "HHHVHHH", I: "E44444E", J: "72222IC", K: "HIKOKIH", L: "GGGGGGV", M: "HRLLHHH",
        N: "HHPLJHH", O: "EHHHHHE", P: "UHHUGGG", Q: "EHHHLID", R: "UHHUKIH", S: "FGGE11U", T: "V444444", U: "HHHHHHE", V: "HHHHHA4", W: "HHHLLLA", X: "HHA4AHH", Y: "HHHA444", Z: "V1248GV",
        0: "EHHHHHE", 1: "4C4444E", 2: "EH1248V", 3: "V2421HE", 4: "26AIV22", 5: "VGU11HE", 6: "68GUHHE", 7: "V124888", 8: "EHHEHHE", 9: "EHHF12C", " ": "0000000", "%": "OP248J3", "-": "000V000"
    })
    spacing: pitch

    Text {
        visible: root.thin
        height: root.pitch * 7
        verticalAlignment: Text.AlignVCenter
        // The colon can have a color of its own here too.
        readonly property bool two: root.colon !== root.color && root.text.includes(":")
        text: two ? root.text.split(":").join(`<font color="${root.colon}">:</font>`) : root.text
        color: root.color
        textFormat: two ? Text.StyledText : Text.PlainText
        font { family: Theme.font; pixelSize: Math.round(root.pitch * 8.6); weight: Font.Light; features: { "tnum": 1 } }
    }
    // A letter is one piece, drawn by letter.frag.
    Repeater {
        model: root.thin ? 0 : root.text.length
        ShaderEffect {
            required property int index
            readonly property string letter: root.text.charAt(index).toUpperCase()
            readonly property bool narrow: letter === ":"
            readonly property string board: root.letters[letter] ?? root.letters[" "]
            readonly property real columns: narrow ? 1 : 5
            readonly property real rows: 7
            readonly property real pitch: root.pitch
            readonly property real wide: root.dot
            readonly property real upper: narrow ? 2 : parseInt(board.slice(0, 4), 32)
            readonly property real lower: narrow ? 4 : parseInt(board.slice(4), 32)
            property real upperWas: upper
            property real lowerWas: lower
            property real roll: 1
            property string shown: letter
            onLetterChanged: {
                const was = root.letters[shown];
                shown = letter;
                if (!root.rolls || index > 4 || !was || !root.letters[letter] || !root.visible || !Theme.moves("digits")) return;
                [upperWas, lowerWas] = [parseInt(was.slice(0, 4), 32), parseInt(was.slice(4), 32)];
                turn.restart();
            }
            NumberAnimation on roll { id: turn; running: false; from: 0; to: 1; duration: Theme.t(520); easing.type: Easing.InOutCubic }
            readonly property color color: narrow ? root.colon : root.color
            readonly property color off: Qt.alpha(root.color, root.unlit)
            width: columns * pitch
            height: rows * pitch
            fragmentShader: Qt.resolvedUrl("letter.frag.qsb")
        }
    }
}
