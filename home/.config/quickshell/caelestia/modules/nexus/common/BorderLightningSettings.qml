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
        text: "Border edge lightning"
    }

    ToggleRow {
        first: true
        last: !BorderLightningState.enabled
        text: "Border edge lightning"
        subtext: "A glowing line around the border that reacts to music"
        checked: BorderLightningState.enabled
        onToggled: BorderLightningState.enabled = checked
    }

    ToggleRow {
        visible: BorderLightningState.enabled
        text: "Lightning arcs"
        subtext: "A thin electric arc that follows the beat"
        checked: BorderLightningState.arcs
        onToggled: BorderLightningState.arcs = checked
    }

    ToggleRow {
        visible: BorderLightningState.enabled
        text: "Rainbow gradient"
        subtext: "Off uses your primary colour"
        checked: BorderLightningState.rainbow
        onToggled: BorderLightningState.rainbow = checked
    }

    ToggleRow {
        visible: BorderLightningState.enabled
        text: "Glow when quiet"
        checked: BorderLightningState.idleGlow
        onToggled: BorderLightningState.idleGlow = checked
    }

    SliderRow {
        visible: BorderLightningState.enabled
        icon: "opacity"
        label: "Opacity"
        valueLabel: Math.round(value * 100) + "%"
        value: BorderLightningState.lineOpacity
        onMoved: v => BorderLightningState.lineOpacity = v
    }

    SliderRow {
        visible: BorderLightningState.enabled
        icon: "blur_on"
        label: "Glow size"
        valueLabel: Math.round(value * 100) + "%"
        value: BorderLightningState.glow
        onMoved: v => BorderLightningState.glow = v
    }

    SliderRow {
        visible: BorderLightningState.enabled
        icon: "rounded_corner"
        label: "Corner rounding"
        valueLabel: BorderLightningState.cornerPx + " px"
        value: BorderLightningState.corner
        onMoved: v => BorderLightningState.corner = v
    }

    SliderRow {
        visible: BorderLightningState.enabled
        last: true
        icon: "speed"
        label: "Flow speed"
        valueLabel: Math.round(value * 100) + "%"
        value: BorderLightningState.speed
        onMoved: v => BorderLightningState.speed = v
    }
}
