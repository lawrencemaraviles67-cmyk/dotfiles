import QtQuick

Item {
    id: root

    property string text: ""
    property color mainColor: "#ffffff"
    property color cyanOffsetColor: "#05d9e8"
    property color magentaOffsetColor: "#ff2a6d"
    property int pixelSize: 22
    property bool bold: true
    property string fontFamily: "JetBrains Mono"
    property real intensity: 0.6
    property bool burst: false

    implicitWidth: mainLabel.implicitWidth + 14
    implicitHeight: mainLabel.implicitHeight + 4

    property real jitterX: 0
    property real jitterY: 0
    property string renderedText: text

    onTextChanged: renderedText = text

    Timer {
        interval: root.burst ? 35 : 110
        running: true
        repeat: true
        onTriggered: {
            const activeChance = root.burst ? 0.95 : (0.22 * root.intensity);
            if (Math.random() < activeChance && root.text.length > 0) {
                const spread = root.burst ? 7.0 : (3.0 * root.intensity);
                root.jitterX = (Math.random() - 0.5) * 2 * spread;
                root.jitterY = (Math.random() - 0.5) * spread;

                if (root.burst || Math.random() < 0.25) {
                    const glyphs = "#@%&*+=/<>[]01";
                    let chars = root.text.split("");
                    const pos = Math.floor(Math.random() * chars.length);
                    if (chars[pos] !== " ") {
                        chars[pos] = glyphs[Math.floor(Math.random() * glyphs.length)];
                    }
                    root.renderedText = chars.join("");
                    restoreTimer.restart();
                }
            } else {
                root.jitterX = 0;
                root.jitterY = 0;
            }
        }
    }

    Timer {
        id: restoreTimer
        interval: 55
        repeat: false
        onTriggered: root.renderedText = root.text
    }

    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -root.jitterX
        anchors.verticalCenterOffset: root.jitterY
        text: root.renderedText
        color: root.cyanOffsetColor
        opacity: (Math.abs(root.jitterX) > 0.1) ? 0.78 : 0.0
        font.family: root.fontFamily
        font.pixelSize: root.pixelSize
        font.bold: root.bold
        font.letterSpacing: 2.2
    }

    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.jitterX
        anchors.verticalCenterOffset: -root.jitterY
        text: root.renderedText
        color: root.magentaOffsetColor
        opacity: (Math.abs(root.jitterX) > 0.1) ? 0.78 : 0.0
        font.family: root.fontFamily
        font.pixelSize: root.pixelSize
        font.bold: root.bold
        font.letterSpacing: 2.2
    }

    Text {
        id: mainLabel
        anchors.centerIn: parent
        text: root.renderedText
        color: root.mainColor
        font.family: root.fontFamily
        font.pixelSize: root.pixelSize
        font.bold: root.bold
        font.letterSpacing: 2.2
    }
}
