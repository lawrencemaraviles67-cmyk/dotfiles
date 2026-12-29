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
        text: "Bar visualiser"
    }

    ToggleRow {
        first: true
        last: !BarVisualiserState.enabled
        text: "Bar visualiser"
        subtext: "Music-reactive bars above the clock"
        checked: BarVisualiserState.enabled
        onToggled: BarVisualiserState.enabled = checked
    }

    ToggleRow {
        visible: BarVisualiserState.enabled
        text: "Mirror"
        subtext: "Bass in the middle, highs toward the ends"
        checked: BarVisualiserState.mirror
        onToggled: BarVisualiserState.mirror = checked
    }

    SliderRow {
        visible: BarVisualiserState.enabled
        icon: "opacity"
        label: "Opacity"
        valueLabel: Math.round(value * 100) + "%"
        value: BarVisualiserState.barOpacity
        onMoved: v => BarVisualiserState.barOpacity = v
    }

    SliderRow {
        visible: BarVisualiserState.enabled
        icon: "width"
        label: "Size"
        valueLabel: Math.round(value * 100) + "%"
        value: BarVisualiserState.size
        onMoved: v => BarVisualiserState.size = v
    }

    SliderRow {
        visible: BarVisualiserState.enabled
        icon: "line_weight"
        label: "Thickness"
        valueLabel: BarVisualiserState.px + " px"
        value: BarVisualiserState.thickness
        onMoved: v => BarVisualiserState.thickness = v
    }

    SliderRow {
        visible: BarVisualiserState.enabled
        icon: "density_medium"
        label: "Spacing"
        valueLabel: BarVisualiserState.gap + " px"
        value: BarVisualiserState.spacing
        onMoved: v => BarVisualiserState.spacing = v
    }

    SliderRow {
        visible: BarVisualiserState.enabled
        last: true
        icon: "bar_chart"
        label: "Number of bars"
        valueLabel: BarVisualiserState.count
        value: BarVisualiserState.density
        onMoved: v => BarVisualiserState.density = v
    }
}
