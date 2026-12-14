import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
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
    contentWidth: fittedContentWidth(Style.space(240))
    contentHeight: popup.fittedContentHeight(rows.implicitHeight)

    Column {
      id: rows
      width: parent.width
      spacing: Style.space(4)

      Repeater {
        model: root.services
        delegate: Button {
          id: control
          required property var modelData
          readonly property string serviceName: modelData.name
          readonly property string serviceUnit: modelData.unit
          readonly property string safeName: serviceName.replace(/[&<>\r\n\t]/g, " ").trim()
          property bool available: false
          property bool runningService: false
          property bool checked: false
          property bool failed: false
          width: rows.width
          text: failed ? strings.t("failed").arg(safeName)
                : !checked ? strings.t("checking").arg(safeName)
                : !available ? strings.t("unavailable").arg(safeName)
                : strings.t(runningService ? "stop" : "start").arg(safeName)
          enabled: checked && available && !toggleProcess.running && !activeProcess.running && !loadProcess.running
          Component.onCompleted: if (root.popupOpen) loadProcess.running = true
          onClicked: {
            failed = false
            toggleProcess.command = ["systemctl", "--user", runningService ? "stop" : "start", serviceUnit]
            toggleProcess.running = true
          }

          Connections {
            target: root
            function onPopupOpenChanged() {
              if (root.popupOpen) {
                control.available = false
                control.checked = false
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
                control.checked = true
              }
            }
          }

          Process {
            id: activeProcess
            command: ["systemctl", "--user", "is-active", "--quiet", control.serviceUnit]
            onExited: function(code) {
              control.runningService = code === 0
              control.checked = true
            }
          }

          Process {
            id: toggleProcess
            onExited: function(code) {
              control.failed = code !== 0
              if (code === 0) activeProcess.running = true
            }
          }
        }
      }
    }
  }
}
