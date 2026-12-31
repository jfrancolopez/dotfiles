import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "jfranco.peripherals"
  implicitWidth: trigger.implicitWidth
  implicitHeight: trigger.implicitHeight

  property bool popupOpen: false
  property var services: [
    { name: "KDE Connect", unit: "kdeconnectd.service" },
    { name: "Lan Mouse", unit: "lan-mouse.service" }
  ]
  readonly property string home: Quickshell.env("HOME") || ""
  readonly property color foreground: root.bar && root.bar.barForeground !== undefined
    ? root.bar.barForeground : Commons.Color.foreground

  function close() { popupOpen = false }

  function loadServices(content) {
    try {
      var parsed = JSON.parse(content)
      if (!parsed || !Array.isArray(parsed.services) || parsed.services.length > 12) return
      var seen = ({})
      var valid = []
      for (var i = 0; i < parsed.services.length; i++) {
        var entry = parsed.services[i]
        if (!entry || typeof entry.name !== "string" || typeof entry.unit !== "string") continue
        var name = entry.name.replace(/[&<>]/g, "").trim().slice(0, 48)
        var unit = entry.unit.trim()
        if (!name || !/^[A-Za-z0-9_.@-]+\.service$/.test(unit) || seen[unit]) continue
        seen[unit] = true
        valid.push({ name: name, unit: unit })
      }
      services = valid
    } catch (e) {
      // Keep the last known-good service list if the file is being edited.
    }
  }

  FileView {
    path: root.home + "/.config/omarchy/peripheral-services.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.loadServices(text())
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  WidgetButton {
    id: trigger
    anchors.fill: parent
    bar: root.bar
    text: "󰌢"
    tooltipText: strings.t("title")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.popupOpen = !root.popupOpen
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: fittedContentWidth(Style.space(360))
    contentHeight: popup.fittedContentHeight(rows.implicitHeight)

    Column {
      id: rows
      width: parent.width
      spacing: Style.space(8)

      Text {
        text: strings.t("title")
        color: root.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
        width: parent.width
      }

      Text {
        text: strings.t("subtitle")
        color: Qt.darker(root.foreground, 1.5)
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        width: parent.width
      }

      Repeater {
        model: root.services
        delegate: Row {
          id: control
          required property var modelData
          readonly property string app: serviceUnit === "kdeconnectd.service" ? "kdeconnect-app"
            : serviceUnit === "lan-mouse.service" ? root.home + "/.local/share/dotfiles/bin/lan-mouse" : ""
          readonly property string serviceName: modelData.name
          readonly property string serviceUnit: modelData.unit
          readonly property string safeName: serviceName.replace(/[&<>\r\n\t]/g, " ").trim()
          property bool available: false
          property bool runningService: false
          property bool stateLoaded: false
          property bool failed: false
          property bool busy: false
          width: rows.width
          Component.onCompleted: if (root.popupOpen) loadProcess.running = true
          spacing: Style.space(8)

          Toggle {
            id: power
            width: control.width - (launch.visible ? launch.width + control.spacing : 0)
            label: control.safeName
            description: control.failed ? strings.t("failed")
                        : !control.stateLoaded ? strings.t("checking")
                        : !control.available ? strings.t("unavailable")
                        : strings.t(control.runningService ? "running" : "stopped")
            checked: control.available && control.runningService
            enabled: control.stateLoaded && control.available && !control.busy && !loadProcess.running && !activeProcess.running
            onClicked: {
              control.failed = false
              control.busy = true
              toggleProcess.command = ["systemctl", "--user", control.runningService ? "stop" : "start", control.serviceUnit]
              toggleProcess.running = true
            }
          }

          Button {
            id: launch
            anchors.verticalCenter: power.verticalCenter
            visible: control.app !== ""
            enabled: power.enabled && power.checked
            opacity: enabled ? 1 : 0.45
            bordered: true
            focusable: true
            text: strings.t("open")
            onClicked: {
              Quickshell.execDetached([control.app])
              root.close()
            }
          }

          Connections {
            target: root
            function onPopupOpenChanged() {
              if (root.popupOpen) {
                control.available = false
                control.stateLoaded = false
                control.failed = false
                loadProcess.running = true
              }
            }
          }

          Process {
            id: loadProcess
            command: ["systemctl", "--user", "show", "--property=LoadState", "--value", control.serviceUnit]
            stdout: StdioCollector { id: loadStateOutput; waitForEnd: true }
            onExited: function(code) {
              control.available = code === 0 && String(loadStateOutput.text).trim() === "loaded"
              if (control.available) {
                activeProcess.running = true
              } else {
                control.runningService = false
                control.stateLoaded = true
              }
            }
          }

          Process {
            id: activeProcess
            command: ["systemctl", "--user", "is-active", "--quiet", control.serviceUnit]
            onExited: function(code) {
              control.runningService = code === 0
              control.stateLoaded = true
              control.busy = false
            }
          }

          Process {
            id: toggleProcess
            onExited: function(code) {
              control.failed = code !== 0
              if (code === 0) activeProcess.running = true
              else control.busy = false
            }
          }
        }
      }

      Text {
        visible: root.services.length === 0
        text: strings.t("empty")
        color: Qt.darker(root.foreground, 1.5)
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        width: parent.width
      }
    }
  }
}
