pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// One notification, in the notch or in the list. It keeps a copy of the words, because a notification that is
// closed is gone at once, and this still has to fade out.
Item {
    id: root
    property var it
    property bool brief: false
    property var copy: null
    signal done

    function remember(): void {
        const image = it.image || it.appIcon || "";
        copy = {
            app: it.appName, title: it.summary, body: (it.body ?? "").replace(/<[^>]*>/g, ""), own: !!it.image,
            urgent: it.urgency === NotificationUrgency.Critical,
            // Only pictures of this computer. An address would tell a stranger that you got the message.
            picture: !image || /^image:\/\/icon\/\w+:\/\//.test(image) ? "" : image.startsWith("/") ? "file://" + image : /^(file|image):/.test(image) ? image : image.includes(":") ? "" : Quickshell.iconPath(image, true),
            reply: it.hasInlineReply, hint: it.inlineReplyPlaceholder,
            choices: [...it.actions ?? []].filter(action => !["default", "inline-reply"].includes(action.identifier)).slice(0, 3).map(action => action.text)
        };
    }
    onItChanged: {
        if (!it) return;
        if (copy && visible) swap.restart();
        else remember();
    }
    // Another one while this is showing: the words change by fading.
    SequentialAnimation {
        id: swap
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 110; easing.type: Easing.InQuad }
        ScriptAction { script: if (root.it) root.remember() }
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutQuad }
    }
    Connections { target: root.it; function onSummaryChanged(): void { root.remember(); } function onBodyChanged(): void { root.remember(); } }

    function choose(name: string): void {
        const action = [...it?.actions ?? []].find(a => name ? a.text === name : a.identifier === "default");
        if (action) action.invoke();
        else if (!name) it?.dismiss();
        done();
    }

    implicitHeight: Math.max(42, words.height) + 24

    TapHandler { onTapped: root.choose("") }

    ClippingRectangle {
        x: 12
        y: 12
        width: 42
        height: 42
        radius: Theme.r(13)
        color: root.copy?.urgent ? Theme.alert : Theme.raised
        Icon { anchors.centerIn: parent; visible: !root.copy?.picture; path: Icons.bell; color: root.copy?.urgent ? Theme.ground : Theme.accent }
        Image { anchors { fill: parent; margins: root.copy?.own ? 0 : 7 } source: root.copy?.picture ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(84, 84) }
    }

    Column {
        id: words
        x: 66
        y: 12
        width: parent.width - x - 44
        spacing: 2
        Label { width: parent.width; text: root.copy?.app ?? ""; visible: text !== ""; size: 12; color: Theme.soft }
        Label { width: parent.width; text: root.copy?.title ?? ""; size: 14; strong: true; wrapMode: Text.Wrap; maximumLineCount: 2 }
        Label { width: parent.width; text: root.copy?.body ?? ""; visible: text !== ""; size: 13; color: Qt.alpha(Theme.ink, 0.85); wrapMode: Text.Wrap; maximumLineCount: root.brief ? 2 : 4 }
        Item { width: 1; height: 6; visible: choices.visible }
        Row {
            id: choices
            spacing: 6
            visible: (root.copy?.choices.length ?? 0) > 0 || (root.copy?.reply ?? false) && !answer.visible
            // A message of your phone, or a chat. The answer is typed in the list, where the keyboard is.
            Pick { visible: (root.copy?.reply ?? false) && !answer.visible; height: 30; text: "Reply"; onTapped: { Notifs.replying = root.it; if (!root.brief) { root.done(); Ui.side = 0; Ui.toggle("hub", Ui.screen); } } }
            Repeater {
                model: root.copy?.choices ?? []
                Rectangle {
                    id: button
                    required property string modelData
                    width: Math.min(130, name.implicitWidth + 24)
                    height: 30
                    radius: Theme.r(10)
                    color: over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                    scale: press.pressed ? 0.95 : 1
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Behavior on scale { NumberAnimation { duration: 90 } }
                    Label { id: name; anchors.centerIn: parent; width: Math.min(implicitWidth, 110); text: button.modelData; size: 12; strong: true }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.choose(button.modelData) }
                }
            }
        }
        Field {
            id: answer
            visible: root.brief && (root.copy?.reply ?? false) && Notifs.replying === root.it
            width: parent.width + 30
            hint: root.copy?.hint || "Reply"
            onVisibleChanged: if (visible) focused.start()
            Timer { id: focused; interval: 80; running: answer.visible; onTriggered: answer.input.forceActiveFocus() }
            onAccepted: if (text.trim()) { root.it.sendInlineReply(text.trim()); Notifs.replying = null; root.it.dismiss(); }
        }
    }

    Rectangle {
        anchors { right: parent.right; rightMargin: 8 }
        y: 8
        width: 32
        height: 32
        radius: 16
        color: cross.hovered ? Theme.raised : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Icon { anchors.centerIn: parent; path: Icons.close; size: 14; color: cross.hovered ? Theme.ink : Theme.soft }
        HoverHandler { id: cross; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { root.it?.dismiss(); root.done(); } }
    }
}
