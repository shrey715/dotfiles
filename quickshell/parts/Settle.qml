import QtQuick
import qs

// How a list comes back when it was pulled past its end. `rebound: Settle {}`
Transition { NumberAnimation { properties: "x,y"; duration: Theme.t(320); easing.type: Easing.OutQuint } }
