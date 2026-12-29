pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
// >>> desktop-extras
import qs.services
// <<< desktop-extras
import qs.utils
import qs.modules.bar.popouts as BarPopouts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property bool disabled: Strings.testRegexList(Config.bar.excludedScreens, screen.name)

    readonly property int clampedWidth: Math.max(Config.border.minThickness, thickness) // desktop-extras-was:    readonly property int clampedWidth: Math.max(Config.border.minThickness, implicitWidth)
    readonly property int padding: Math.max(Tokens.padding.small, Config.border.thickness)
    readonly property int contentWidth: Tokens.sizes.bar.innerWidth + padding * 2
    readonly property int exclusiveZone: !disabled && (Config.bar.persistent || screenState.bar) ? contentWidth : Config.border.thickness
    readonly property bool shouldBeVisible: !fullscreen && !disabled && (Config.bar.persistent || screenState.bar || isHovered)
    property bool isHovered
// >>> desktop-extras
    readonly property string side: ExtrasState.barSide
    readonly property bool horiz: side === "top" || side === "bottom"
    implicitWidth: horiz ? (parent?.width ?? 0) : thickness
    implicitHeight: horiz ? thickness : 0
// <<< desktop-extras

    function closeTray(): void {
        (content.item as Bar)?.closeTray();
    }

    function checkPopout(y: real): void {
        (content.item as Bar)?.checkPopout(y);
    }

    function handleWheel(y: real, angleDelta: point): void {
        (content.item as Bar)?.handleWheel(y, angleDelta);
    }

    clip: true
    visible: thickness > Config.border.thickness // desktop-extras-was:    visible: width > Config.border.thickness
    property real thickness: fullscreen ? 0 : Config.border.thickness // desktop-extras-was:    implicitWidth: fullscreen ? 0 : Config.border.thickness

    states: State {
        name: "visible"
        when: root.shouldBeVisible

        PropertyChanges {
            root.thickness: root.contentWidth // desktop-extras-was:            root.implicitWidth: root.contentWidth
        }
    }

    transitions: [
        Transition {
            from: ""
            to: "visible"

            Anim {
                target: root
                property: "thickness" // desktop-extras-was:                property: "implicitWidth"
            }
        },
        Transition {
            from: "visible"
            to: ""

            Anim {
                target: root
                property: "thickness" // desktop-extras-was:                property: "implicitWidth"
                type: Anim.Emphasized
            }
        }
    ]

    Loader {
        id: content

        width: root.contentWidth; height: root.horiz ? root.width : root.height // desktop-extras-was:        anchors.top: parent.top
        rotation: root.horiz ? -90 : 0; transformOrigin: Item.TopLeft // desktop-extras-was:        anchors.bottom: parent.bottom
        x: root.horiz || root.side === "right" ? 0 : root.width - width; y: root.side === "top" ? root.height : root.side === "bottom" ? root.contentWidth : 0 // desktop-extras-was:        anchors.right: parent.right

        active: root.shouldBeVisible

        sourceComponent: Bar {
            width: root.contentWidth
            screen: root.screen
            screenState: root.screenState
            popouts: root.popouts // qmllint disable incompatible-type
            fullscreen: root.fullscreen
        }
    }
}
