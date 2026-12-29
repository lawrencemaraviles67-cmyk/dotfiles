pragma Singleton
import QtQuick

QtObject {
    id: root

    property int currentIndex: 0
    property bool glitchBurst: false

    readonly property var modes: [
        {
            key: "Z",
            name: "ZORIUM",
            subtitle: "REAWAKENED // CORE",
            quote: "THE ORIGIN SIGNAL NEVER FADED.",
            primary: "#ff2a6d",
            secondary: "#05d9e8",
            glow: "#ff2a6d",
            bg: "#09070f",
            panel: "#120e1d",
            wingCount: 6,
            spinSpeed: 1.4,
            glitchIntensity: 0.75
        },
        {
            key: "X",
            name: "CALAMITY",
            subtitle: "OVERDRIVE // APEX",
            quote: "SHATTER THE BOUNDARY OF REALITY.",
            primary: "#ff3b1f",
            secondary: "#ffb800",
            glow: "#ff5500",
            bg: "#0e0606",
            panel: "#1c0b0b",
            wingCount: 8,
            spinSpeed: 2.3,
            glitchIntensity: 1.0
        },
        {
            key: "C",
            name: "ASTRAL",
            subtitle: "CELESTIAL // HARMONY",
            quote: "STARLIGHT CONVERGES IN SILENCE.",
            primary: "#38bdf8",
            secondary: "#c084fc",
            glow: "#7dd3fc",
            bg: "#060b16",
            panel: "#0d172a",
            wingCount: 6,
            spinSpeed: 0.8,
            glitchIntensity: 0.35
        },
        {
            key: "V",
            name: "VOID",
            subtitle: "SINGULARITY // NULL",
            quote: "ZERO LIGHT. INFINITE PRESSURE.",
            primary: "#a855f7",
            secondary: "#ec4899",
            glow: "#9333ea",
            bg: "#07040d",
            panel: "#130a22",
            wingCount: 4,
            spinSpeed: 1.1,
            glitchIntensity: 0.9
        },
        {
            key: "B",
            name: "CHRONO",
            subtitle: "TEMPORAL // FRACTURE",
            quote: "EVERY SECOND SPLITS INTO TWO.",
            primary: "#10b981",
            secondary: "#fde047",
            glow: "#34d399",
            bg: "#040d0a",
            panel: "#0a1f18",
            wingCount: 12,
            spinSpeed: 1.8,
            glitchIntensity: 0.55
        },
        {
            key: "N",
            name: "CORRUPTION",
            subtitle: "ERR_0xDEAD // GLITCH",
            quote: "DATA_STREAM_UNSTABLE [///]",
            primary: "#f43f5e",
            secondary: "#22d3ee",
            glow: "#fb7185",
            bg: "#08080c",
            panel: "#14141f",
            wingCount: 8,
            spinSpeed: 2.8,
            glitchIntensity: 1.2
        }
    ]

    readonly property var currentMode: modes[currentIndex]

    function setMode(idx) {
        if (idx < 0 || idx >= modes.length)
            return;
        currentIndex = idx;
        triggerGlitch();
    }

    function nextMode() {
        setMode((currentIndex + 1) % modes.length);
    }

    function prevMode() {
        setMode((currentIndex - 1 + modes.length) % modes.length);
    }

    function triggerGlitch() {
        glitchBurst = true;
        burstTimer.restart();
    }

    property Timer burstTimer: Timer {
        interval: 340
        repeat: false
        onTriggered: root.glitchBurst = false
    }
}
