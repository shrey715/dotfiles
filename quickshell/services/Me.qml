pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Who uses this computer, for a greeting. The first name of the account, unless you gave another one in Settings.
Singleton {
    id: root
    property string account: ""
    readonly property string name: Prefs.now.callMe.trim() || account
    Process {
        running: true
        command: ["sh", "-c", 'getent passwd "$(id -un)" | cut -d: -f5 | cut -d, -f1']
        stdout: StdioCollector { onStreamFinished: root.account = text.trim().split(/\s+/)[0] ?? "" }
    }
    function greet(date: var): string {
        const hour = date.getHours();
        return (hour < 5 ? "Good night" : hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening") + (name ? ", " + name : "");
    }
}
