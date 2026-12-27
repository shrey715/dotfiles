pragma ComponentBehavior: Bound

import QtQuick


// Text on a board of dots. Letters are seven rows of five; one character is one row, in base 32.
Row {
    id: root
    property string text
    property int pitch: 6
    property int dot: 4
    property real unlit: 0.12          // how much of the dots that are off can be seen
    property color color: "#f4f4f2"
    property color colon: color

    readonly property var letters: ({
        A: "EHHVHHH", B: "UHHUHHU", C: "EHGGGHE", D: "SIHHHIS", E: "VGGUGGV", F: "VGGUGGG", G: "EHGNHHF", H: "HHHVHHH", I: "E44444E", J: "72222IC", K: "HIKOKIH", L: "GGGGGGV", M: "HRLLHHH",
        N: "HHPLJHH", O: "EHHHHHE", P: "UHHUGGG", Q: "EHHHLID", R: "UHHUKIH", S: "FGGE11U", T: "V444444", U: "HHHHHHE", V: "HHHHHA4", W: "HHHLLLA", X: "HHA4AHH", Y: "HHHA444", Z: "V1248GV",
        0: "EHHHHHE", 1: "4C4444E", 2: "EH1248V", 3: "V2421HE", 4: "26AIV22", 5: "VGU11HE", 6: "68GUHHE", 7: "V124888", 8: "EHHEHHE", 9: "EHHF12C", " ": "0000000", "%": "OP248J3", "-": "000V000"
    })
    spacing: pitch

    Repeater {
        model: root.text.toUpperCase().split("")

        Grid {
            id: letter
            required property string modelData
            readonly property bool narrow: modelData === ":"
            readonly property string rows: root.letters[modelData] ?? root.letters[" "]
            columns: narrow ? 1 : 5

            Repeater {
                model: letter.columns * 7

                Item {
                    id: cell
                    required property int index
                    readonly property bool on: letter.narrow ? index === 2 || index === 4 : (parseInt(letter.rows[Math.floor(index / 5)], 32) >> (4 - index % 5) & 1) === 1
                    width: root.pitch
                    height: root.pitch
                    Rectangle {
                        anchors.centerIn: parent
                        width: root.dot
                        height: root.dot
                        radius: root.dot / 2
                        visible: cell.on || root.unlit > 0
                        color: letter.narrow && cell.on ? root.colon : Qt.alpha(root.color, cell.on ? 1 : root.unlit)
                        Behavior on color { ColorAnimation { duration: 220 } }
                    }
                }
            }
        }
    }
}
