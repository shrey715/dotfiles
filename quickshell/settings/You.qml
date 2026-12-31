import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    property int times: 0            // so the picture is read again
    Process { id: pick; command: ["sh", "-c", 'f=$("$HOME/.local/bin/desk-files" --title="Your picture" --file-filter="Pictures | *.jpg *.jpeg *.png *.webp") && convert "$f[0]" -auto-orient -resize 512x512^ -gravity center -extent 512x512 "png:$HOME/.face.new" && mv -f "$HOME/.face.new" "$HOME/.face" && "$(readlink -f ~/.config/quickshell)/../fastfetch/logo"']; onExited: root.times++ }
    Group {
        Item {
            width: parent.width
            height: 112
            ClippingRectangle { x: 0; y: 8; width: 96; height: 96; radius: 48; color: Theme.raised; Image { anchors.fill: parent; source: "file://" + Quickshell.env("HOME") + "/.face?" + root.times; cache: false; sourceSize: Qt.size(192, 192); fillMode: Image.PreserveAspectCrop } }
            Label { x: 126; anchors.verticalCenter: parent.verticalCenter; text: Quickshell.env("USER"); size: 19; strong: true }
            Pick { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } text: "Change picture"; onClicked: pick.running = true }
        }
    }
    Group { Line { name: "Name in greetings"; Field { anchors.verticalCenter: parent.verticalCenter; width: 220; placeholderText: Me.account; text: Prefs.now.callMe; onEditingFinished: Prefs.set("callMe", text.trim()); onAccepted: Prefs.set("callMe", text.trim()) } } }
    Entry { width: root.width; icon: Icons.lock; name: "Change password"; onTapped: Launch.app(["kitty", "--title", "Password", "sh", "-c", "passwd; read -r _"], "kitty", "") }
}
