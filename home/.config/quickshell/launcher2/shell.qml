import QtQuick
import Quickshell
import qs.modules.launcher

ShellRoot {
    settings.watchFiles: false

    Variants {
        model: Quickshell.screens

        NewLauncher {
            required property var modelData

            screen: modelData
        }
    }
}
