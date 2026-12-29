pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
// >>> desktop-extras
import qs.services
// <<< desktop-extras
import qs.components.filedialog

Item {
    id: root

    required property ScreenState screenState
    required property FileDialog facePicker

    readonly property var dashboardTabs: {
        const allTabs = [
            {
                component: dashComponent,
                iconName: "dashboard",
                text: Tr.tr("Dashboard"),
                enabled: Config.dashboard.showDashboard
            },
            {
                component: mediaComponent,
                iconName: "queue_music",
                text: Tr.tr("Media"),
                enabled: Config.dashboard.showMedia
            },
            {
                component: performanceComponent,
                iconName: "speed",
                text: Tr.tr("Performance"),
                enabled: Config.dashboard.showPerformance
            },
            {
                component: weatherComponent,
                iconName: "cloud",
                text: Tr.tr("Weather"),
                enabled: Config.dashboard.showWeather
            }
        ];
// >>> desktop-extras
        if (ExtrasState.chatTab)
            allTabs.push({component: chatComponent, iconName: "smart_toy", text: "Chat", enabled: true});
        if (ExtrasState.clockTab)
            allTabs.push({component: clockComponent, iconName: "alarm", text: "Clock", enabled: true});
        if (ExtrasState.notesTab)
            allTabs.push({component: notesComponent, iconName: "sticky_note_2", text: "Notes", enabled: true});
// <<< desktop-extras
        return allTabs.filter(tab => tab.enabled);
    }

    readonly property real nonAnimWidth: view.implicitWidth + viewWrapper.anchors.margins * 2
    readonly property real nonAnimHeight: tabs.implicitHeight + tabs.anchors.topMargin + view.implicitHeight + viewWrapper.anchors.margins * 2

    implicitWidth: nonAnimWidth
    implicitHeight: nonAnimHeight

// >>> desktop-extras
    // keeps the dashboard open when the mouse leaves
    Connections {
        target: root.screenState

        function onDashboardChanged(): void {
            if (ExtrasState.dashPinBtn && ExtrasState.dashPin && !root.screenState.dashboard)
                root.screenState.dashboard = true;
        }
    }

    Rectangle {
        visible: ExtrasState.dashPinBtn
        z: 10
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 10
        anchors.rightMargin: 12
        width: 34
        height: 34
        radius: ExtrasState.dashPin ? 10 : 17
        color: ExtrasState.dashPin ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

        Behavior on radius {
            NumberAnimation { duration: 200; easing.type: Easing.OutBack }
        }

        MaterialIcon {
            anchors.centerIn: parent
            text: ExtrasState.dashPin ? "keep" : "keep_off"
            color: ExtrasState.dashPin ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
            fontStyle: Tokens.font.icon.size(18).build()
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: ExtrasState.dashPin = !ExtrasState.dashPin
        }
    }


// <<< desktop-extras
    Tabs {
        id: tabs

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: CUtils.clamp(anchors.margins - Config.border.thickness, 0, anchors.margins)
        anchors.margins: Tokens.padding.large

        nonAnimWidth: root.nonAnimWidth - anchors.margins * 2
        screenState: root.screenState
        tabs: root.dashboardTabs
    }

    ClippingRectangle {
        id: viewWrapper

        anchors.top: tabs.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.large

        radius: Tokens.rounding.large
        color: "transparent"

        Flickable {
            id: view

            readonly property int currentIndex: root.screenState.dashboardTab
            readonly property Item currentItem: {
                repeater.count; // Trigger update on count change
                return repeater.itemAt(currentIndex);
            }

            anchors.fill: parent

            flickableDirection: Flickable.HorizontalFlick

            implicitWidth: currentItem?.implicitWidth ?? 0
            implicitHeight: currentItem?.implicitHeight ?? 0

            contentX: currentItem?.x ?? 0
            contentWidth: row.implicitWidth
            contentHeight: row.implicitHeight

            onContentXChanged: {
                if (!moving || !currentItem)
                    return;

                const x = contentX - currentItem.x;
                if (x > currentItem.implicitWidth / 2)
                    root.screenState.dashboardTab = Math.min(root.screenState.dashboardTab + 1, tabs.count - 1);
                else if (x < -currentItem.implicitWidth / 2)
                    root.screenState.dashboardTab = Math.max(root.screenState.dashboardTab - 1, 0);
            }

            onDragEnded: {
                if (!currentItem)
                    return;

                const x = contentX - currentItem.x;
                if (x > currentItem.implicitWidth / 10)
                    root.screenState.dashboardTab = Math.min(root.screenState.dashboardTab + 1, tabs.count - 1);
                else if (x < -currentItem.implicitWidth / 10)
                    root.screenState.dashboardTab = Math.max(root.screenState.dashboardTab - 1, 0);
                else
                    contentX = Qt.binding(() => currentItem?.x ?? 0);
            }

            RowLayout {
                id: row

                Repeater {
                    id: repeater

                    model: ScriptModel {
                        values: root.dashboardTabs
                    }

                    delegate: Loader {
                        id: paneLoader

                        required property int index
                        required property var modelData

                        Layout.alignment: Qt.AlignTop

                        sourceComponent: modelData.component

                        Component.onCompleted: active = Qt.binding(() => {
                            if (index === view.currentIndex)
                                return true;
                            const vx = Math.floor(view.visibleArea.xPosition * view.contentWidth);
                            const vex = Math.floor(vx + view.visibleArea.widthRatio * view.contentWidth);
                            return (vx >= x && vx <= x + implicitWidth) || (vex >= x && vex <= x + implicitWidth);
                        })
                    }
                }
            }

            Component {
                id: dashComponent

                Dash {
                    screenState: root.screenState
                    facePicker: root.facePicker
                }
            }

            Component {
                id: mediaComponent

                Media {
                    screenState: root.screenState
                }
            }

            Component {
                id: performanceComponent

                Performance {}
            }

            Component {
                id: weatherComponent

                WeatherTab {}
            }

// >>> desktop-extras
            Component {
                id: chatComponent

                ChatTab {
                    isCurrent: root.screenState.dashboard && root.dashboardTabs[root.screenState.dashboardTab]?.text === "Chat"
                }
            }

            Component {
                id: clockComponent

                ClockTab {
                    isCurrent: root.screenState.dashboard && root.dashboardTabs[root.screenState.dashboardTab]?.text === "Clock"
                }
            }

            Component {
                id: notesComponent

                NotesTab {
                    isCurrent: root.screenState.dashboard && root.dashboardTabs[root.screenState.dashboardTab]?.text === "Notes"
                }
            }

// <<< desktop-extras
            Behavior on contentX {
                Anim {}
            }
        }
    }

    Behavior on implicitWidth {
        Anim {}
    }

    Behavior on implicitHeight {
        Anim {}
    }
}
