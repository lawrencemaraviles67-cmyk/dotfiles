pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.nexus.common

// Everything about the laptop: when Arch went on it, who made it, and every part inside.
PageBase {
    id: root

    property var sections: []
    property string heroTitle: ""
    property string heroSub: ""
    property string kind: ""
    readonly property bool isPc: kind === "pc"
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("about-laptop.sh").toString().replace("file://", ""))

    title: isPc ? "About PC" : "About laptop"

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            running: true
            command: ["bash", root.script]
            stdout: StdioCollector {
                onStreamFinished: {
                    const order = [], map = {};
                    for (const line of text.split("\n")) {
                        const p = line.split("\t");
                        if (p.length < 3 || !p[2].trim())
                            continue;
                        if (p[0] === "_hero") {
                            if (p[1] === "kind")
                                root.kind = p[2].trim();
                            else if (p[1] === "title")
                                root.heroTitle = p[2].trim();
                            else
                                root.heroSub = p[2].trim();
                            continue;
                        }
                        if (!map[p[0]]) {
                            map[p[0]] = [];
                            order.push(p[0]);
                        }
                        map[p[0]].push({
                            label: p[1],
                            value: p[2].trim()
                        });
                    }
                    root.sections = order.map(n => ({
                                name: n,
                                rows: map[n]
                            }));
                }
            }
        }

        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: hero.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: hero

                anchors.centerIn: parent
                width: parent.width - Tokens.padding.largeIncreased * 2
                spacing: Tokens.spacing.small

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !root.isPc
                    text: "laptop_mac"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.extraLarge
                }

                // a PC case: no battery was found, so this is a desktop
                Item {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.isPc
                    implicitWidth: 52
                    implicitHeight: 70

                    Rectangle {
                        anchors.fill: parent
                        radius: 9
                        color: "transparent"
                        border.width: 3
                        border.color: Colours.palette.m3primary
                    }
                    Rectangle {
                        x: 9
                        y: 10
                        width: 34
                        height: 5
                        radius: 2.5
                        color: Colours.palette.m3primary
                        opacity: 0.55
                    }
                    Rectangle {
                        x: 9
                        y: 20
                        width: 34
                        height: 5
                        radius: 2.5
                        color: Colours.palette.m3primary
                        opacity: 0.3
                    }
                    Repeater {
                        model: 4

                        Rectangle {
                            required property int index

                            x: 11 + index * 8
                            y: 33
                            width: 3
                            height: 14
                            radius: 1.5
                            color: Colours.palette.m3primary
                            opacity: 0.3
                        }
                    }
                    Rectangle {
                        x: 22
                        y: 54
                        width: 8
                        height: 8
                        radius: 4
                        color: Colours.palette.m3primary
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: root.heroTitle || (root.isPc ? "This PC" : "This laptop")
                    font: Tokens.font.headline.small
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: root.heroSub || "Reading the hardware..."
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.medium
                }
            }
        }

        Repeater {
            model: root.sections

            ColumnLayout {
                id: sec

                required property var modelData

                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall / 2

                SectionHeader {
                    text: sec.modelData.name
                }

                Repeater {
                    model: sec.modelData.rows

                    InfoRow {
                        required property var modelData
                        required property int index

                        first: index === 0
                        last: index === sec.modelData.rows.length - 1
                        label: modelData.label
                        value: modelData.value
                    }
                }
            }
        }
    }
}
