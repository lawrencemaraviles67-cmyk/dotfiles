pragma Singleton

import QtQuick
import Caelestia.I18n

QtObject {
    id: root

    readonly property list<var> pages: [
        // Appearance
        {
            label: Tr.tr("Wallpaper & style"),
            icon: "palette",
            description: Tr.tr("Wallpaper, fonts, colours"),
            category: "appearance"
// >>> desktop-extras
        },
        {
            label: Tr.tr("Background"),
            icon: "wallpaper",
            description: Tr.tr("Visualisers, screen effects"),
            category: "appearance"
        },
        {
            label: Tr.tr("Desktop extras"),
            icon: "tune",
            description: Tr.tr("Privacy, power, lights, sound"),
            category: "appearance"
        },
        {
            label: Tr.tr("Palette"),
            icon: "palette",
            description: Tr.tr("Your own templates filled with the shell colours"),
            category: "appearance"
        },
        {
            label: Tr.tr("Keybinds"),
            icon: "keyboard",
            description: Tr.tr("Your own Hyprland keybinds, without duplicates"),
            category: "appearance"
        },
        {
            label: Tr.tr("Composing"),
            icon: "piano",
            description: Tr.tr("Write, play and export short tunes on a piano roll"),
            category: "appearance"
// <<< desktop-extras
        },

        // Connectivity
        // TODO
        // {
        //     label: Tr.tr("Display"),
        //     icon: "monitor",
        //     description: Tr.tr("Output configuration"),
        //     category: "connectivity"
        // },
        {
            label: Tr.tr("Network"),
            icon: "wifi",
            description: Tr.tr("Wi-Fi, ethernet, VPN"),
            category: "connectivity"
        },
        {
            label: Tr.tr("Connected devices"),
            icon: "devices_other",
            description: Tr.tr("Bluetooth, pairing"),
            category: "connectivity",
            noFill: true
        },
        {
            label: Tr.tr("Audio"),
            icon: "volume_up",
            description: Tr.tr("App volumes, sound devices"),
            category: "connectivity"
        },

        // System
        {
            label: Tr.tr("Updates"),
            icon: "update",
            description: Tr.tr("System updates"),
            category: "system"
        },
        {
            label: Tr.tr("Plugins"),
            icon: "extension",
            description: Tr.tr("Manage plugins"),
            category: "system"
        },

        // Shell
        {
            label: Tr.tr("Panels"),
            icon: "dock_to_bottom",
            description: Tr.tr("Dashboard, taskbar, launcher, sidebar"),
            category: "shell"
        },
        {
            label: Tr.tr("Apps"),
            icon: "apps",
            description: Tr.tr("Default apps, favourites, hidden apps"),
            category: "shell"
        },
        {
            label: Tr.tr("Services"),
            icon: "build",
            description: Tr.tr("Poll intervals, lyrics backend"),
            category: "shell"
        },
        {
            label: Tr.tr("Language & region"),
            icon: "globe",
            description: Tr.tr("UI language, weather location, display units"),
            category: "shell"
        },

        // About
        {
            label: Tr.tr("About"),
            icon: "info",
            description: Tr.tr("System information, credits"),
            category: "about"
// >>> desktop-extras
        },
        {
            label: Tr.tr("About laptop"),
            icon: "laptop_mac",
            description: Tr.tr("When you installed Arch, hardware, manufacturer"),
            category: "about"
        },
        {
            label: Tr.tr("Notes"),
            icon: "sticky_note_2",
            description: Tr.tr("Your notes, saved as files in caelestia-notes"),
            category: "about"
// <<< desktop-extras
        },
    ]
}
