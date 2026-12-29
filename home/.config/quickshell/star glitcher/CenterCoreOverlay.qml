import QtQuick
import QtQuick.Layouts

Item {
    id: root

    implicitWidth: 460
    implicitHeight: 270

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 8

        ZoriumSigil {
            Layout.alignment: Qt.AlignHCenter
            primaryColor: ModeData.currentMode.primary
            secondaryColor: ModeData.currentMode.secondary
            wingCount: ModeData.currentMode.wingCount
            spinSpeed: ModeData.currentMode.spinSpeed
            burst: ModeData.glitchBurst
        }

        GlitchText {
            Layout.alignment: Qt.AlignHCenter
            text: ModeData.currentMode.name
            mainColor: "#ffffff"
            cyanOffsetColor: ModeData.currentMode.secondary
            magentaOffsetColor: ModeData.currentMode.primary
            pixelSize: 28
            intensity: ModeData.currentMode.glitchIntensity
            burst: ModeData.glitchBurst
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "- " + ModeData.currentMode.subtitle + " -"
            color: ModeData.currentMode.secondary
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            font.bold: true
            font.letterSpacing: 2.5
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "\"" + ModeData.currentMode.quote + "\""
            color: ModeData.currentMode.primary
            font.family: "JetBrains Mono"
            font.pixelSize: 11
            font.italic: true
            font.letterSpacing: 1.2
        }

        SpectrumVisualizer {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            implicitWidth: 320
            implicitHeight: 30
            barCount: 28
            primaryColor: ModeData.currentMode.primary
            secondaryColor: ModeData.currentMode.secondary
            energy: ModeData.currentMode.spinSpeed * 0.75
            burst: ModeData.glitchBurst
        }
    }
}
