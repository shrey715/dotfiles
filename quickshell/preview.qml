import QtQuick
import Quickshell
import qs.preview

// A look at a file without its app: bin/desk-preview. A program of its own, so it takes no memory while it is closed, and a
// video that can't be read doesn't take the bar with it.
ShellRoot {
    settings.watchFiles: false
    Sheet {}
}
