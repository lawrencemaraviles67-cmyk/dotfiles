// Shows one phone app
pragma ComponentBehavior: Bound

import QtQuick
import QtWayland.Compositor

Item {
    id: root

    property var app: null
    property Item surface: null
    property bool wantsKeyboard // a text box in the app is being typed in

    clip: true

    // Apps may try to drag themselves around; let them drag this instead
    Item {
        id: dragDummy
    }

    Repeater {
        model: root.app ? [root.app] : []

        ShellSurfaceItem {
            id: item

            required property var modelData

            shellSurface: modelData.surface
            moveItem: dragDummy
            autoCreatePopupItems: true
            // Apps with a minimum size are shrunk to fit
            transformOrigin: Item.TopLeft
            scale: width > 0 && height > 0 ? Math.min(1, root.width / width, root.height / height) : 1

            Component.onCompleted: {
                root.surface = item;
                item.takeFocus();
                item.forceActiveFocus();
            }
        }
    }

    Timer {
        interval: 300
        repeat: true
        running: root.visible
        onTriggered: root.wantsKeyboard = root.surface?.inputMethodQuery(Qt.ImEnabled, 0) === true
    }
}
