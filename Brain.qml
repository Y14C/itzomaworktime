import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "Rules.js" as Engine

// The one running copy of the Get to Work timer: it counts, pauses while nobody is there, and draws the warning and
// the flash on every screen. The state lives in $XDG_RUNTIME_DIR, which is emptied at sign-out, so a shell restart
// carries on where it was and a new sign-in starts a fresh 15 minutes.
Item {
  id: root

  property bool locked: false                        // set by the widget from the bar
  property int screensavers: 0                       // screensaver windows open, one per screen
  readonly property bool away: locked || screensavers > 0

  property var timer: Engine.fresh()
  readonly property bool flashing: timer.flashLeft > 0
  readonly property bool warning: !away && Engine.warning(timer)

  // Time counts from tick to tick, so sleep and clock changes never count as slacking.
  property real last: Date.now()
  property real savedAt: 0
  property int frame: 0
  readonly property int sleepGap: 10000              // no ticks for this long: the machine slept
  readonly property string session: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || ""

  // Each colour stays a third of a second. Never faster: more than three flashes a second can set off seizures.
  readonly property int frameTime: 334
  // The flash's text: a big line, and usually a smaller one below it.
  readonly property string bigText: strings.t("line." + timer.line)
  readonly property string smallText: {
    var key = "line." + timer.line + ".small", text = strings.t(key)
    return text === key ? "" : text
  }

  // The screen's four corners, clockwise from the top left. Every beat each corner takes the next one's colours, so two
  // are always green (across from each other), one black and one white.
  readonly property var looks: [
    { back: "#00d42a", text: "#000000" },
    { back: "#000000", text: "#00d42a" },
    { back: "#00d42a", text: "#000000" },
    { back: "#ffffff", text: "#000000" }
  ]

  function set(next) {
    timer = next
    save()
  }
  function save() {
    savedAt = Date.now()
    stateFile.setText(Engine.save(timer, session))
  }
  function press(name) {
    advance()
    if (name === "game") set(Engine.game(timer))
    else if (name === "more") set(Engine.more(timer))
    else if (name === "work") set(Engine.work(timer))
  }
  function advance() {
    if (away) return
    var now = Date.now(), dt = now - last
    last = now
    var wasFlashing = flashing
    if (dt > sleepGap) timer = Engine.back(timer, dt)
    else timer = Engine.tick(timer, dt)
    if (wasFlashing !== flashing || now - savedAt >= 5000 || now < savedAt) save()
  }

  onAwayChanged: {
    var now = Date.now()
    if (!away) timer = Engine.back(timer, now - last)   // `last` stood still since they left
    last = now
    save()
  }

  Component.onCompleted: {
    timer = Engine.load(stateFile.text(), session)
    last = Date.now()
    save()
  }

  Timer {
    interval: root.flashing ? root.frameTime : 1000
    running: !root.away
    repeat: true
    onTriggered: {
      if (root.flashing) root.frame = (root.frame + 1) % root.looks.length
      root.advance()
    }
  }

  FileView {
    id: stateFile
    path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/itzomaworktime.json"
    blockLoading: true
    printErrors: false
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!event || event.data !== "org.omarchy.screensaver") return
      if (event.name === "openlayer") root.screensavers++
      else if (event.name === "closelayer") root.screensavers = Math.max(0, root.screensavers - 1)
    }
  }

  // Ends by itself when the flash is over, also if the shell dies; stopping it early puts the volume back too.
  Process {
    id: sound
  }
  readonly property bool flashShown: flashing && !away
  onFlashShownChanged: {
    if (flashShown) {
      frame = 0
      sound.command = ["bash", String(Qt.resolvedUrl("sound.sh")).replace(/^file:\/\//, ""),
        (timer.flashLeft / 1000).toFixed(1), String(timer.line)]
    }
    sound.running = flashShown
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // ---- The flash: over everything, fullscreen games included, taking every click and key ----
  Variants {
    model: root.flashShown ? Quickshell.screens : []

    PanelWindow {
      id: flash
      required property var modelData
      screen: modelData
      color: "#ffffff"   // the lines between the corners
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "itzomaworktime"

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        onWheel: function(wheel) { wheel.accepted = true }
      }

      Grid {
        id: corners
        readonly property int line: 4
        x: line
        y: line
        columns: 2
        spacing: line

        Repeater {
          model: [0, 1, 3, 2]   // left to right, top to bottom, as places on the clockwise round
          Rectangle {
            id: corner
            required property int modelData
            readonly property var look: root.looks[(modelData + root.frame) % root.looks.length]
            width: (flash.width - corners.line * 3) / 2
            height: (flash.height - corners.line * 3) / 2
            color: look.back

            Column {
              anchors.centerIn: parent
              width: corner.width * 0.9
              spacing: corner.height * 0.04

              FlashText {
                height: corner.height * (root.smallText ? 0.4 : 0.8)
                wrapMode: Text.WordWrap
                text: root.bigText
                color: corner.look.text
                font.pixelSize: Math.max(1, Math.round(corner.height * 0.3))
              }
              FlashText {
                visible: text !== ""
                height: corner.height * 0.2
                text: root.smallText
                color: corner.look.text
                font.pixelSize: Math.max(1, Math.round(corner.height * 0.12))
              }
            }
          }
        }
      }
    }
  }

  // As big as fits, up to its font size.
  component FlashText: Text {
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.bold: true
    fontSizeMode: Text.Fit
    minimumPixelSize: 10
  }

  // ---- The one-minute warning: a small label at the top, above fullscreen games; clicks go through it ----
  Variants {
    model: root.warning ? Quickshell.screens : []

    PanelWindow {
      required property var modelData
      screen: modelData
      color: "transparent"
      anchors.top: true
      margins.top: Style.space(48)
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "itzomaworktime-warning"
      mask: Region {}
      implicitWidth: label.implicitWidth + Style.space(32)
      implicitHeight: label.implicitHeight + Style.space(20)

      Rectangle {
        anchors.fill: parent
        radius: Style.cornerRadius
        color: Commons.Color.popups.background
        border.width: 2
        border.color: Commons.Color.urgent
        Text {
          id: label
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: strings.t("warning")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.heading
          font.bold: true
        }
      }
    }
  }
}
