pragma Singleton

import Quickshell
import Quickshell.Io

// Shared by the phone and the toggle in Caelestia settings
Singleton {
    property alias lockEnabled: adapter.lockEnabled
// >>> desktop-extras
    property alias phoneEnabled: adapter.phoneEnabled
// <<< desktop-extras
    property alias appsInPhone: adapter.appsInPhone
    property alias keyboard: adapter.keyboard
    property alias edgeLight: adapter.edgeLight
    property alias confirmClose: adapter.confirmClose
    property alias confirmNotif: adapter.confirmNotif
    property alias navIcons: adapter.navIcons
    property alias userPassword: adapter.userPassword
    property alias universalViz: adapter.universalViz
    property alias brightViz: adapter.brightViz
    property alias auroraViz: adapter.auroraViz
    property alias audioSigil: adapter.audioSigil
    property alias vizTags: adapter.vizTags // comma separated, empty means everything

    function hasTag(tag: string): bool {
        return vizTags.split(",").includes(tag);
    }

    function setTag(tag: string, on: bool): void {
        const tags = vizTags.split(",").filter(t => t && t !== tag);
        if (on)
            tags.push(tag);
        vizTags = tags.join(",");
    }
    property alias pinHash: cache.pinHash // memory only, gone when the shell restarts

    PersistentProperties {
        id: cache

        reloadableId: "phonePin"
        property string pinHash
    }

    FileView {
        path: `${Quickshell.env("HOME")}/.config/caelestia/phone.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter

            property bool lockEnabled
// >>> desktop-extras
            property bool phoneEnabled: true
// <<< desktop-extras
            property bool appsInPhone
            property bool keyboard
            property bool edgeLight
            property bool confirmClose: true
            property bool confirmNotif: true
            property bool navIcons
            property bool userPassword
            property bool universalViz
            property bool brightViz
            property bool auroraViz: true
            property bool audioSigil: true
            property string vizTags
        }
    }
}
