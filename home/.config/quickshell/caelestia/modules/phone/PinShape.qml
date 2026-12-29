import QtQuick
import M3Shapes
import qs.services

MaterialShape {
    readonly property list<int> choices: [MaterialShape.Slanted, MaterialShape.Arch, MaterialShape.Fan, MaterialShape.Arrow, MaterialShape.SemiCircle, MaterialShape.Triangle, MaterialShape.Diamond, MaterialShape.ClamShell, MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.Sunny, MaterialShape.VerySunny, MaterialShape.Cookie4Sided, MaterialShape.Ghostish, MaterialShape.SoftBurst]

    implicitSize: 26
    color: Colours.palette.m3primary
    shape: choices[Math.floor(Math.random() * choices.length)]
}
