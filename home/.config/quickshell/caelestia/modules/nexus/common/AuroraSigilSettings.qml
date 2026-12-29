import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

ColumnLayout {
    id: root

    Layout.fillWidth: true
    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Aurora borealis"
    }

    ToggleRow {
        first: true
        last: !AuroraState.enabled
        text: "Aurora borealis"
        subtext: "Audio-reactive northern lights on the desktop"
        checked: AuroraState.enabled
        onToggled: AuroraState.enabled = checked
    }

    ToggleRow {
        visible: AuroraState.enabled
        text: "Hide behind windows"
        subtext: "Only show when no tiled windows are open"
        checked: AuroraState.autoHide
        onToggled: AuroraState.autoHide = checked
    }

    ToggleRow {
        visible: AuroraState.enabled
        text: "Theme colours"
        subtext: "Off uses classic green / cyan / violet"
        checked: AuroraState.schemeColours
        onToggled: AuroraState.schemeColours = checked
    }

    ToggleRow {
        visible: AuroraState.enabled
        text: "Hang from the top"
        checked: AuroraState.fromTop
        onToggled: AuroraState.fromTop = checked
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "height"
        label: "Height"
        valueLabel: Math.round(AuroraState.heightRatio * 100) + "%"
        value: (AuroraState.heightRatio - 0.2) / (1 - 0.2)
        onMoved: v => AuroraState.heightRatio = 0.2 + v * (1 - 0.2)
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "brightness_6"
        label: "Brightness when quiet"
        valueLabel: Math.round(AuroraState.idleOpacity * 100) + "%"
        value: (AuroraState.idleOpacity - 0) / (1 - 0)
        onMoved: v => AuroraState.idleOpacity = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "graphic_eq"
        label: "Sensitivity"
        valueLabel: AuroraState.sensitivity.toFixed(2) + "x"
        value: (AuroraState.sensitivity - 0.3) / (3 - 0.3)
        onMoved: v => AuroraState.sensitivity = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "blur_on"
        label: "Glow"
        valueLabel: AuroraState.glow.toFixed(2) + "x"
        value: (AuroraState.glow - 0) / (5 - 0)
        onMoved: v => AuroraState.glow = 0 + v * (5 - 0)
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "waves"
        label: "Waviness"
        valueLabel: AuroraState.waviness.toFixed(2) + "x"
        value: (AuroraState.waviness - 0) / (2.5 - 0)
        onMoved: v => AuroraState.waviness = 0 + v * (2.5 - 0)
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "speed"
        label: "Flow speed"
        valueLabel: AuroraState.driftSpeed.toFixed(2) + "x"
        value: (AuroraState.driftSpeed - 0) / (3 - 0)
        onMoved: v => AuroraState.driftSpeed = 0 + v * (3 - 0)
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "flash_on"
        label: "Beat flash"
        valueLabel: AuroraState.beatPunch.toFixed(2) + "x"
        value: (AuroraState.beatPunch - 0) / (2.5 - 0)
        onMoved: v => AuroraState.beatPunch = 0 + v * (2.5 - 0)
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "trending_up"
        label: "Rise speed"
        valueLabel: Math.round(AuroraState.attack * 100) + "%"
        value: (AuroraState.attack - 0.05) / (1 - 0.05)
        onMoved: v => AuroraState.attack = 0.05 + v * (1 - 0.05)
    }

    SliderRow {
        visible: AuroraState.enabled
        icon: "trending_down"
        label: "Fall speed"
        valueLabel: Math.round(AuroraState.decay * 100) + "%"
        value: (AuroraState.decay - 0.02) / (0.5 - 0.02)
        onMoved: v => AuroraState.decay = 0.02 + v * (0.5 - 0.02)
    }

    SliderRow {
        visible: AuroraState.enabled
        last: true
        icon: "hd"
        label: "Render quality"
        valueLabel: Math.round(AuroraState.renderScale * 100) + "%"
        value: (AuroraState.renderScale - 0.3) / (1 - 0.3)
        onMoved: v => AuroraState.renderScale = 0.3 + v * (1 - 0.3)
    }

    ResetDefaults {
        what: "aurora borealis"
        onConfirmed: {
            AuroraState.enabled = true;
            AuroraState.autoHide = false;
            AuroraState.schemeColours = true;
            AuroraState.fromTop = false;
            AuroraState.heightRatio = 0.8;
            AuroraState.idleOpacity = 0.3;
            AuroraState.sensitivity = 1.3;
            AuroraState.glow = 2.2;
            AuroraState.waviness = 1.0;
            AuroraState.driftSpeed = 1.0;
            AuroraState.beatPunch = 1.0;
            AuroraState.attack = 0.5;
            AuroraState.decay = 0.09;
            AuroraState.renderScale = 0.75;
        }
    }

    SectionHeader {
        text: "Audio sigil"
    }

    ToggleRow {
        first: true
        last: !SigilState.enabled
        text: "Audio sigil"
        subtext: "The spinning sigil that rises with the music"
        checked: SigilState.enabled
        onToggled: SigilState.enabled = checked
    }

    SliderRow {
        visible: SigilState.enabled
        icon: "opacity"
        label: "Opacity"
        valueLabel: Math.round(SigilState.sigilOpacity * 100) + "%"
        value: (SigilState.sigilOpacity - 0.1) / (1 - 0.1)
        onMoved: v => SigilState.sigilOpacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: SigilState.enabled
        icon: "open_in_full"
        label: "Size"
        valueLabel: Math.round(SigilState.sigilSize) + " px"
        value: (SigilState.sigilSize - 100) / (600 - 100)
        onMoved: v => SigilState.sigilSize = 100 + v * (600 - 100)
    }

    SliderRow {
        visible: SigilState.enabled
        icon: "swap_horiz"
        label: "Horizontal position"
        valueLabel: Math.round(SigilState.posX * 100) + "%"
        value: (SigilState.posX - 0) / (1 - 0)
        onMoved: v => SigilState.posX = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: SigilState.enabled
        icon: "swap_vert"
        label: "Distance from bottom"
        valueLabel: Math.round(SigilState.restMargin) + " px"
        value: (SigilState.restMargin - 0) / (800 - 0)
        onMoved: v => SigilState.restMargin = 0 + v * (800 - 0)
    }

    SliderRow {
        visible: SigilState.enabled
        icon: "air"
        label: "Idle float"
        valueLabel: Math.round(SigilState.floatHeight) + " px"
        value: (SigilState.floatHeight - 0) / (60 - 0)
        onMoved: v => SigilState.floatHeight = 0 + v * (60 - 0)
    }

    SliderRow {
        visible: SigilState.enabled
        icon: "north"
        label: "Jump height"
        valueLabel: Math.round(SigilState.riseHeight) + " px"
        value: (SigilState.riseHeight - 0) / (300 - 0)
        onMoved: v => SigilState.riseHeight = 0 + v * (300 - 0)
    }

    SliderRow {
        visible: SigilState.enabled
        icon: "graphic_eq"
        label: "Sensitivity"
        valueLabel: SigilState.sensitivity.toFixed(2) + "x"
        value: (SigilState.sensitivity - 0.3) / (3 - 0.3)
        onMoved: v => SigilState.sensitivity = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: SigilState.enabled
        last: true
        icon: "rotate_right"
        label: "Idle spin"
        valueLabel: Math.round(SigilState.idleSpin) + "°/s"
        value: (SigilState.idleSpin - 0) / (120 - 0)
        onMoved: v => SigilState.idleSpin = 0 + v * (120 - 0)
    }

    ResetDefaults {
        what: "audio sigil"
        onConfirmed: {
            SigilState.enabled = true;
            SigilState.sigilOpacity = 1.0;
            SigilState.sigilSize = 220;
            SigilState.posX = 0.5;
            SigilState.restMargin = 4;
            SigilState.floatHeight = 5;
            SigilState.riseHeight = 55;
            SigilState.sensitivity = 1.2;
            SigilState.idleSpin = 12;
        }
    }
}
