import QtQuick
import Quickshell.Io
import qs
import qs.parts

// Text and code, in the colors of the desktop. Markdown is laid out. Only the start of a long file is shown.
Item {
    id: root
    property var sheet
    readonly property bool laid: ["md", "markdown"].includes(sheet?.end)
    readonly property bool scrolls: true
    readonly property size wanted: got ? Qt.size(laid ? 780 : Math.max(560, Math.min(sheet.most.width, page.implicitWidth + 56)), Math.max(160, Math.min(sheet.most.height, page.implicitHeight + 32))) : Qt.size(0, 0)
    property bool got: false
    property int lines: 0
    readonly property string said: lines ? lines + (lines === 1 ? " line" : " lines") : ""
    readonly property int most: 120000
    function key(event: var): void {
        const end = Math.max(0, view.contentHeight - view.height), by = ({ [Qt.Key_Down]: 90, [Qt.Key_Up]: -90, [Qt.Key_PageDown]: view.height * 0.9, [Qt.Key_PageUp]: -view.height * 0.9, [Qt.Key_Home]: -1e9, [Qt.Key_End]: 1e9 })[event.key] ?? 0;
        if (event.key === Qt.Key_C && event.modifiers & Qt.ControlModifier) page.copy(); else if (by) view.contentY = Math.max(0, Math.min(end, view.contentY + by));
    }
    // batcat knows the languages. Its sixteen colors become the few of the desktop.
    onSheetChanged: Qt.callLater(() => read.running = true)   // once the command knows the file
    Process {
        id: read
        command: ["sh", "-c", 'wc -l < "$1"; if [ "$3" = md ] || ! command -v batcat > /dev/null; then head -c "$2" -- "$1"; else head -c "$2" -- "$1" | batcat --color=always --style=plain --paging=never --wrap=never --theme=ansi --file-name "$4" 2> /dev/null; fi', "words", root.sheet?.of ?? "", String(root.most), root.laid ? "md" : "", root.sheet?.name ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const cut = text.indexOf("\n"), all = text.slice(cut + 1);
                root.lines = Number(text.slice(0, cut)) || (all ? 1 : 0);
                // Pictures in it would be fetched from the internet.
                page.textFormat = root.laid ? TextEdit.MarkdownText : TextEdit.RichText;
                page.text = root.laid ? all.replace(/<[^>]*>/g, "").replace(/!\[([^\]]*)\](\([^)]*\)|\[[^\]]*\])/g, "$1") : '<pre style="line-height:135%">' + root.colored(all) + "</pre>";
                root.got = true;
            }
        }
    }
    function colored(text: string): string {
        const hue = { 30: Theme.mix(0.45), 31: Theme.second, 32: Theme.soft, 33: Theme.mix(0.82), 34: Theme.mix(0.82), 35: Theme.second, 36: Theme.mix(0.75), 90: Theme.mix(0.5) };
        let out = "", open = false;
        for (const [i, part] of text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").split(/\x1b\[([\d;]*)m/).entries()) {
            if (i % 2 === 0) { out += part; continue; }
            if (open) { out += "</span>"; open = false; }
            const codes = part.split(";").map(Number), color = codes.map(c => hue[c > 90 ? c - 60 : c]).find(Boolean), bold = codes.includes(1);
            if (color || bold) { out += `<span style="${color ? "color:" + color + ";" : ""}${bold ? "font-weight:600" : ""}">`; open = true; }
        }
        return out + (open ? "</span>" : "");
    }
    Rectangle { anchors.fill: parent; radius: Theme.r(18); color: Theme.card }
    Flickable {
        id: view
        Free { view: view }
        anchors { fill: parent; leftMargin: 20; rightMargin: 12; topMargin: 4; bottomMargin: 4 }
        clip: true
        contentWidth: root.laid ? width : Math.max(width, page.implicitWidth)
        contentHeight: page.implicitHeight + 24
        rebound: Settle {}
        TextEdit {
            id: page
            y: 12
            width: root.laid ? view.width - 8 : undefined
            wrapMode: root.laid ? TextEdit.Wrap : TextEdit.NoWrap
            readOnly: true
            selectByMouse: true
            activeFocusOnPress: false
            persistentSelection: true
            color: Theme.ink
            selectionColor: Theme.ink
            selectedTextColor: Theme.ground
            font { family: root.laid ? Theme.font : Theme.mono; pixelSize: root.laid ? 15 : 13 }
        }
    }
}
