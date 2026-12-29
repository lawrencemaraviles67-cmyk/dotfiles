import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services

// Realistic workspace switching: going from workspace 1 to 10 passes through 2, 3, 4 ... 9 one after the other,
// a fixed time apart, so the slide animation plays for every one of them.
Scope {
    id: root

    property int pos: 0
    property int target: 0
    property bool moving: false

    function send(n: int): void {
        Hyprland.dispatch(Hypr.usingLua ? `hl.dsp.focus({ workspace = "${n}" })` : `workspace ${n}`);
    }

    function occupied(n: int): bool {
        const w = Hypr.workspaces.values.find(x => x.id === n);
        return !!w && (w.lastIpcObject?.windows ?? 0) > 0;
    }

    // the next workspace on the way to the target
    function next(from: int): int {
        const dir = target > from ? 1 : -1;
        let k = from + dir;
        while (ExtrasState.wsStepOccupied && k !== target && !occupied(k))
            k += dir;
        return k;
    }

    function go(n: int): void {
        const cur = moving ? pos : Hypr.activeWsId;
        if (!ExtrasState.wsStep || ExtrasState.ultraPerf || n < 1 || Math.abs(n - cur) <= 1) {
            tick.stop();
            moving = false;
            send(n);
            return;
        }
        if (n === cur)
            return;
        target = n;
        pos = cur;
        moving = true;
        step();
        if (moving)
            tick.restart();
    }

    function step(): void {
        pos = next(pos);
        send(pos);
        if (pos === target) {
            moving = false;
            tick.stop();
        }
    }

    Timer {
        id: tick

        interval: Math.max(20, Number(ExtrasState.wsStepMs))
        repeat: true
        onTriggered: root.step()
    }

    Connections {
        target: ExtrasState

        function onWsGo(n: int): void {
            root.go(n);
        }
    }

    // for keybinds: Hyprland does not ask the shell, so bind the key to  qs -c caelestia ipc call wsstep go 10
    IpcHandler {
        function go(n: int): void {
            ExtrasState.wsGo(n);
        }

        target: "wsstep"
    }
}
