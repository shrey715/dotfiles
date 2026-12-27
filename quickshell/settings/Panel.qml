import QtQuick
import qs

// A page of the bar, shown here as well.
Item {
    default property alias page: holder.data
    height: holder.childrenRect.height
    Item { id: holder; width: Theme.panel; height: childrenRect.height; anchors.horizontalCenter: parent.horizontalCenter }
}
