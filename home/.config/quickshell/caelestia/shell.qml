//@ pragma Env QS_CRASHREPORT_URL=https://github.com/caelestia-dots/shell/issues/new?template=crash.yml

import "modules"
import "modules/drawers"
import "modules/background"
import "modules/areapicker"
import "modules/lock"
import QtQuick
import Quickshell
import qs.services

import qs.modules.background
ShellRoot {
    id: root

    settings.watchFiles: false

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    GSFLoader {}
    ServiceLoader {}

    Background {}
    Drawers {}
    AreaPicker {}
    Lock {
        id: lock
    }

    Shortcuts {}
// >>> desktop-extras
    ScreenFx {}
    Overheat {}
    CursorFx {}
    OutlineFront {}
    FakeDim {}
    SessionGuard {}
    AutoReply {}
    ShadowPlay {}
    AlarmEngine {}
    Dock {}
    VKeyboard {}
    LoginFx {}
    FrontViz {}
    Lasso {}
    CenterViz {}
    MediaWall {}
    Snap {}
    DeskIcons {}
    SfxEngine {}
    PaletteEngine {}
    WsStep {}
    WinShadowViz {}
    UtilEngine {}
    WinBorder {}
    VoiceType {}
// <<< desktop-extras
    BatteryMonitor {}
    IdleMonitors {
        lock: lock
    }
}
