import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ApplicationWindow {
    id: win
    width: 498
    height: 528
    minimumWidth: 498
    maximumWidth: 498
    minimumHeight: 528
    maximumHeight: 528
    visible: true
    title: "Border Preview"
    onClosing: event => {
        event.accepted = false
        win.closingSoon = true
        if (!worker.running) Qt.quit()
    }
    function themeValue(key: string, fallback: string): string {
        const match = Quickshell.env("BORDER_THEME").match(new RegExp("^" + key + "\\s*=\\s*\"?(#[a-fA-F0-9]{6})", "m"))
        return match ? match[1] : fallback
    }
    QtObject {
        id: theme
        readonly property color background: win.themeValue("background", "#16242d")
        readonly property color foreground: win.themeValue("foreground", "#d6e2ee")
        readonly property color accent: win.themeValue("accent", "#8bc9eb")
        readonly property bool light: background.hslLightness > 0.5
        readonly property int radius: 8
        readonly property var colors: ({selection: win.themeValue("selection", "#243d56")})
    }
    color: theme.background
    Material.theme: theme.light ? Material.Light : Material.Dark
    Material.background: theme.background
    Material.foreground: theme.foreground
    Material.accent: theme.accent
    readonly property var saved: Quickshell.env("BORDER_SAVED").split(" ").map(Number)
    property int choice: saved[0]
    property bool showing: saved[1] > 0
    readonly property var presets: Quickshell.env("BORDER_PRESETS").trim().split("\n").map(line => {
        const fields = line.split("|")
        return [fields[0], fields[2].split(" ").map(s => "#" + s.slice(6) + s.slice(0,6)), Number(fields[1])]
    })
    readonly property var palettes: [presets.slice(0,8), presets.slice(8,16), presets.slice(16)]
    readonly property var picked: palettes[Math.floor(choice / 8)][choice % 8]
    property string status: qsTr("Unsaved previews revert on close.")
    property bool closingSoon: false
    property bool saving: false
    property bool queued: false
    property var requested: []
    function updateBorder(save = false) {
        win.status = qsTr("Unsaved previews revert on close.")
        if (save) {
            win.saving = true
            win.requested = [String(choice), String(showing ? Math.round(strength.value) : 0)]
        }
        if (worker.running) { win.queued = true; return }
        runNext()
    }
    function runNext() {
        win.queued = false
        const current = [String(choice), String(showing ? Math.round(strength.value) : 0)]
        const save = win.requested.length > 0
        worker.command = [Quickshell.env("HOME") + "/.local/bin/borderpreview", save ? "--save" : "--preview"]
            .concat(save ? win.requested : current)
        if (save && win.requested.join() !== current.join()) win.queued = true
        win.requested = []
        worker.running = true
    }
    Process {
        id: worker
        onExited: (code, result) => {
            if (win.queued && code === 0) { win.runNext(); return }
            if (code !== 0) {
                win.requested = []
                win.status = qsTr("Could not apply the border.")
                win.closingSoon = false
            } else if (worker.command[1] === "--save") {
                win.status = win.choice === 0 && win.showing && strength.value === 100 ?
                    qsTr("Local override cleared.") : qsTr("Saved on this computer.")
            }
            win.saving = false
            if (win.closingSoon) Qt.quit()
        }
    }
    function selectPreset(i: int) {
        choice = (i + 24) % 24
        tabs.currentIndex = Math.floor(choice / 8)
        showing = true
        updateBorder()
    }
    function toggle() { showing = !showing; updateBorder() }
    function reset() {
        strength.value = 100
        selectPreset(0)
    }
    Shortcut { sequence: "Space"; onActivated: win.toggle() }
    Shortcut { sequence: "Ctrl+S"; onActivated: win.updateBorder(true) }
    Shortcut { sequence: "R"; onActivated: win.reset() }
    Shortcut { sequence: "Right"; onActivated: win.selectPreset(win.choice + 1) }
    Shortcut { sequence: "Left"; onActivated: win.selectPreset(win.choice - 1) }
    Shortcut { sequence: "O"; onActivated: win.selectPreset(8) }
    Shortcut { sequence: "H"; onActivated: win.selectPreset(16) }
    Shortcut { sequence: "Q"; onActivated: win.close() }
    Shortcut { sequence: "Escape"; onActivated: win.close() }
    Shortcut { sequence: "?"; onActivated: help.open() }
    component Sample: Rectangle {
        required property var stops
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: stops[0] }
            GradientStop { position: stops.length === 5 ? 0.25 : 0; color: stops.length === 5 ? stops[1] : stops[0] }
            GradientStop { position: stops.length === 5 ? 0.5 : 0; color: stops.length === 5 ? stops[2] : stops[0] }
            GradientStop { position: stops.length === 5 ? 0.75 : 1; color: stops.length === 5 ? stops[3] : stops[stops.length - 1] }
            GradientStop { position: 1; color: stops[stops.length - 1] }
        }
    }
    ColumnLayout {
        anchors.centerIn: parent
        width: 450
        spacing: 10
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true
        RowLayout {
            Layout.fillWidth: true
            Label { text: qsTr("Active border"); font.pixelSize: 22; font.bold: true; Layout.fillWidth: true }
            Switch {
                objectName: "toggle"
                checked: win.showing
                focusPolicy: Qt.NoFocus
                onClicked: win.toggle()
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            color: "transparent"
            radius: theme.radius
            Sample {
                anchors.fill: parent
                radius: theme.radius
                stops: win.picked[1]
                opacity: win.showing ? strength.value / 100 : 0
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                color: theme.colors.selection
                radius: Math.max(0, theme.radius - 2)
            }
            Label {
                anchors.centerIn: parent
                text: win.showing ? win.picked[0] + "    " + win.picked[1]
                    .filter(s => s !== "#00000000").slice(0,2).map(s => "#" + s.slice(-6).toUpperCase()).join(" → ")
                    + (win.picked[2] ? "   " + win.picked[2] + "°" : "") : qsTr("Off")
                font.pixelSize: 15
            }
        }
        TabBar {
            id: tabs
            Component.onCompleted: currentIndex = Math.floor(win.choice / 8)
            Layout.fillWidth: true
            TabButton { text: qsTr("Colors"); focusPolicy: Qt.NoFocus }
            TabButton { text: "Omarchy"; focusPolicy: Qt.NoFocus }
            TabButton { text: qsTr("Community"); focusPolicy: Qt.NoFocus }
        }
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: 6
            rowSpacing: 6
            Repeater {
                model: win.palettes[Math.max(0, tabs.currentIndex)]
                delegate: AbstractButton {
                    id: preset
                    required property int index
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 104
                    implicitHeight: 58
                    focusPolicy: Qt.NoFocus
                    Accessible.name: modelData[0]
                    onClicked: win.selectPreset(tabs.currentIndex * 8 + index)
                    background: Rectangle {
                        radius: theme.radius
                        color: preset.hovered ? theme.colors.selection : "transparent"
                        border.color: win.choice === tabs.currentIndex * 8 + preset.index ? theme.accent : "transparent"
                        Sample {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 9; width: parent.width - 20; height: 17; radius: 4
                            stops: preset.modelData[1]
                        }
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 31
                            font.pixelSize: 13
                            text: preset.modelData[0]
                        }
                    }
                }
            }
        }
        RowLayout {
            Label { text: qsTr("Intensity"); Layout.fillWidth: true }
            Label { text: Math.round(strength.value) + "%"; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight }
        }
        Slider {
            id: strength
            Layout.fillWidth: true
            from: 0; to: 100; stepSize: 1
            value: win.saved[1] || 100
            focusPolicy: Qt.NoFocus
            onMoved: { win.showing = true; win.updateBorder() }
        }
        Label { text: win.status; font.pixelSize: 13; Layout.fillWidth: true }
        RowLayout {
            Button { text: qsTr("Reset"); focusPolicy: Qt.NoFocus; onClicked: win.reset(); Material.roundedScale: theme.radius }
            Item { Layout.fillWidth: true }
            Button { text: qsTr("Close"); focusPolicy: Qt.NoFocus; onClicked: win.close(); Material.roundedScale: theme.radius }
            Button {
                id: saveButton
                text: qsTr("Save locally")
                implicitWidth: 136
                implicitHeight: 40
                enabled: !win.saving
                focusPolicy: Qt.NoFocus
                onClicked: win.updateBorder(true)
                background: Rectangle {
                    radius: theme.radius
                    color: theme.accent
                    opacity: saveButton.down || !saveButton.enabled ? 0.7 : 1
                }
                contentItem: Label {
                    text: saveButton.text
                    color: theme.accent.hslLightness > 0.55 ? "#101820" : "#ffffff"
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
    Popup {
        id: help
        objectName: "help"
        anchors.centerIn: Overlay.overlay
        focus: true
        modal: true
        contentItem: Label { text: qsTr("← / →   Browse\nO   Lumon\nH   Hyprland\nSpace   Toggle\nCtrl+S   Save locally\nR   Reset\nEsc   Close") }
    }
}
