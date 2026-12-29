import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import qs.components
import qs.services

// Power saver, balanced and performance, the same profiles power-profiles-daemon offers.
StyledRect {
    id: root

    readonly property var profiles: [
        {
            "p": PowerProfile.PowerSaver,
            "icon": "energy_savings_leaf",
            "label": "Power saver",
            "show": true
        },
        {
            "p": PowerProfile.Balanced,
            "icon": "balance",
            "label": "Balanced",
            "show": true
        },
        {
            "p": PowerProfile.Performance,
            "icon": "rocket_launch",
            "label": "Performance",
            "show": PowerProfiles.hasPerformanceProfile
        }
    ]

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + Tokens.padding.large * 2
    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        StyledText {
            text: "Power profile"
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Repeater {
                model: root.profiles.filter(x => x.show)

                StyledRect {
                    id: chip

                    required property var modelData
                    readonly property bool active: PowerProfiles.profile === modelData.p

                    Layout.fillWidth: true
                    implicitHeight: chipRow.implicitHeight + Tokens.padding.medium * 2
                    radius: Tokens.rounding.full
                    color: active ? Colours.palette.m3primary : Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

                    RowLayout {
                        id: chipRow

                        anchors.centerIn: parent
                        spacing: Tokens.spacing.small

                        MaterialIcon {
                            text: chip.modelData.icon
                            color: chip.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        }

                        StyledText {
                            text: chip.modelData.label
                            color: chip.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                            font: Tokens.font.body.small
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: PowerProfiles.profile = chip.modelData.p
                    }
                }
            }
        }
    }
}
