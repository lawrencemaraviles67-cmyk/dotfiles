import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.modules.nexus.common
import qs.services

PageBase {
    id: root

    title: Tr.tr("Panels")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        NavRow {
            first: true
            icon: "dashboard"
            text: Tr.tr("Dashboard")
            subtext: Config.dashboard.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(1)
        }

        NavRow {
            icon: "dock_to_bottom"
            text: Tr.tr("Taskbar")
            subtext: Config.bar.persistent ? Tr.tr("Always visible") : Config.bar.showOnHover ? Tr.tr("Reveal on hover") : Tr.tr("Reveal on drag")
            onClicked: root.nState.openSubPage(2)
        }

        NavRow {
            icon: "apps"
            text: Tr.tr("Launcher")
            subtext: Config.launcher.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(3)
        }

        NavRow {
            icon: "dock_to_right"
            text: Tr.tr("Sidebar")
            subtext: Config.sidebar.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(4)
        }

        NavRow {
            icon: "construction"
            text: Tr.tr("Utilities")
            subtext: Config.utilities.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(5)
        }

// >>> desktop-extras
        NavRow {
            icon: "smart_toy"
            text: "AI chat"
            subtext: "Chat tab, speak mode, voice, memory"
            onClicked: root.nState.openSubPage(11)
        }

        NavRow {
            icon: "smartphone"
            text: "Phone extras"
            subtext: "Phone cards, text back, placement"
            onClicked: root.nState.openSubPage(12)
        }

        NavRow {
            icon: "screen_record"
            text: "Shadowplay"
            subtext: "Recorder, replay, floating panel"
            onClicked: root.nState.openSubPage(13)
        }

        NavRow {
            icon: "dock_to_bottom"
            text: "Dock"
            subtext: "Pinned apps, outline, glow, icon recolor"
            onClicked: root.nState.openSubPage(14)
        }

        NavRow {
            icon: "keyboard"
            text: "Virtual keyboard"
            subtext: "On-screen keyboard"
            onClicked: root.nState.openSubPage(15)
        }

        NavRow {
            icon: "apps"
            text: "New launcher"
            subtext: "Second launcher and its style"
            onClicked: root.nState.openSubPage(16)
        }

        SectionHeader {
            text: "Phone"
        }

// <<< desktop-extras
// >>> desktop-extras
        ToggleRow {
            text: "Phone widget"
            subtext: "The hover phone in the bottom-left corner"
            checked: PhoneSettings.phoneEnabled
            onToggled: PhoneSettings.phoneEnabled = checked
        }

// <<< desktop-extras
        ToggleRow {
            text: "Apps inside the phone"
            subtext: "Open apps and windows in the hover phone instead of on the desktop"
            checked: PhoneSettings.appsInPhone
            onToggled: PhoneSettings.appsInPhone = checked
        }

        ToggleRow {
            text: "Phone keyboard"
            subtext: "Show an on-screen keyboard in the hover phone"
            checked: PhoneSettings.keyboard
            onToggled: PhoneSettings.keyboard = checked
        }

        ToggleRow {
            text: "Edge lighting border"
            subtext: "A glowing border on the hover phone that moves with the music"
            checked: PhoneSettings.edgeLight
            onToggled: PhoneSettings.edgeLight = checked
        }

        ToggleRow {
            text: "Confirm before closing windows"
            subtext: "Ask before the hover phone closes a window or app"
            checked: PhoneSettings.confirmClose
            onToggled: PhoneSettings.confirmClose = checked
        }

        ToggleRow {
            text: "Confirm before clearing notifications"
            subtext: "Ask before the hover phone clears notifications"
            checked: PhoneSettings.confirmNotif
            onToggled: PhoneSettings.confirmNotif = checked
        }

        ToggleRow {
            text: "Navigation icons"
            subtext: "Square, circle and triangle buttons at the bottom of the hover phone"
            checked: PhoneSettings.navIcons
            onToggled: PhoneSettings.navIcons = checked
        }

        ToggleRow {
            text: "Universal visualiser"
            subtext: "The dashboard visualiser reacts to all sound, not just the media player"
            checked: PhoneSettings.universalViz
            onToggled: PhoneSettings.universalViz = checked
        }

        ToggleRow {
            text: "Bright visualiser"
            subtext: "Show the dashboard visualiser at full brightness"
            checked: PhoneSettings.brightViz
            onToggled: PhoneSettings.brightViz = checked
        }

        ToggleRow {
            text: "Visualiser filter: Educational"
            subtext: "Only show the visualiser for educational apps (turn on several to mix; none means everything)"
            checked: PhoneSettings.hasTag("educational")
            onToggled: PhoneSettings.setTag("educational", checked)
        }

        ToggleRow {
            text: "Visualiser filter: Coding"
            subtext: "Only show the visualiser for coding apps (turn on several to mix; none means everything)"
            checked: PhoneSettings.hasTag("coding")
            onToggled: PhoneSettings.setTag("coding", checked)
        }

        ToggleRow {
            text: "Visualiser filter: Terminal"
            subtext: "Only show the visualiser for terminal apps (turn on several to mix; none means everything)"
            checked: PhoneSettings.hasTag("terminal")
            onToggled: PhoneSettings.setTag("terminal", checked)
        }

        ToggleRow {
            text: "Visualiser filter: Browser"
            subtext: "Only show the visualiser for browser apps (turn on several to mix; none means everything)"
            checked: PhoneSettings.hasTag("browser")
            onToggled: PhoneSettings.setTag("browser", checked)
        }

        ToggleRow {
            text: "Visualiser filter: Gaming"
            subtext: "Only show the visualiser for gaming apps (turn on several to mix; none means everything)"
            checked: PhoneSettings.hasTag("gaming")
            onToggled: PhoneSettings.setTag("gaming", checked)
        }

        ToggleRow {
            text: "Visualiser filter: Social media"
            subtext: "Only show the visualiser for social media apps (turn on several to mix; none means everything)"
            checked: PhoneSettings.hasTag("social")
            onToggled: PhoneSettings.setTag("social", checked)
        }

        ToggleRow {
            text: "Aurora background visualiser"
            subtext: "Show the aurora borealis audio visualiser on the desktop background"
            checked: PhoneSettings.auroraViz
            onToggled: PhoneSettings.auroraViz = checked
        }

        ToggleRow {
            text: "Audio sigil"
            subtext: "Show the audio-reactive sigil on the desktop background"
            checked: PhoneSettings.audioSigil
            onToggled: PhoneSettings.audioSigil = checked
        }

        ToggleRow {
            text: "Unlock phone with your password"
            subtext: "Use your login password on the phone lock screen instead of a PIN (wrong tries can lock your account)"
            checked: PhoneSettings.userPassword
            onToggled: PhoneSettings.userPassword = checked
        }

        ToggleRow {
            last: true
            text: "Lock phone"
            subtext: "Put a PIN lock screen on the hover phone"
            checked: PhoneSettings.lockEnabled
            onToggled: {
                PhoneSettings.lockEnabled = checked;
                if (!checked)
                    PhoneSettings.pinHash = "";
            }
        }
    }
}
