import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Rules.js" as Engine

// Get to Work. The bar shows an icon for the mode (sofa, gamepad,
// briefcase) and the time left. Click: a card with the three buttons. There is deliberately no way to turn it off or
// to skip a flash. The rules are in Rules.js; Brain.qml runs them and draws the flash.
//
// The bar holds one copy of this widget per monitor. The first copy leads: only it has a Brain, and every copy shows
// and controls the leader's.
BarWidget {
  id: root
  moduleName: "itzomaworktime"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool leader: false
  property Item leaderItem: null
  readonly property var ownBrain: brainLoader.item
  readonly property var brain: leader ? ownBrain : (leaderItem ? leaderItem.ownBrain : null)
  readonly property var timer: brain ? brain.timer : Engine.fresh()
  readonly property string timeLeft: Engine.clock(timer.left)
  readonly property var icons: ({ slack: "󰒹", game: "󰊗", work: "󰃖" })

  property bool popupOpen: false
  function close() { popupOpen = false }

  function peers() {
    var list = bar && typeof bar.moduleWidgets === "function" ? bar.moduleWidgets(moduleName) : []
    if (list.indexOf(root) < 0) list.push(root)
    return list
  }
  // Every copy decides from the same list, so they agree on one leader.
  function elect() {
    var first = peers()[0]
    leader = first === root
    leaderItem = leader ? null : first
  }
  function electAll() {
    var list = peers()
    for (var i = 0; i < list.length; i++) list[i].elect()
  }
  function pick(name) {
    if (brain) brain.press(name)
    popupOpen = false
  }

  Component.onCompleted: Qt.callLater(electAll)
  onBarChanged: Qt.callLater(electAll)
  // The leader's copy went away (its monitor did): pick a new one, which carries on from the saved state.
  onLeaderItemChanged: if (!leader && !leaderItem) Qt.callLater(electAll)

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Without a bar (a preview) nothing runs.
  Loader {
    id: brainLoader
    active: root.leader && root.bar !== null
    source: "Brain.qml"
    onLoaded: item.locked = Qt.binding(function() { return !!root.bar && root.bar.sessionLocked })
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    active: !!root.brain && root.brain.warning
    text: root.vertical ? root.icons[root.timer.mode] : root.icons[root.timer.mode] + " " + root.timeLeft
    tooltipText: strings.t("tooltip." + root.timer.mode).arg(root.timeLeft)
    onPressed: function(mouseButton) { if (mouseButton === Qt.LeftButton) root.popupOpen = !root.popupOpen }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    readonly property int listWidth: Style.space(240)
    contentWidth: popup.fittedContentWidth(listWidth + popup.padding * 2
      + Border.left(popup.borderSpec) + Border.right(popup.borderSpec))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: popup.listWidth
      spacing: Style.space(8)

      Text {
        textFormat: Text.PlainText
        text: strings.t("title." + root.timer.mode)
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Text {
        width: parent.width
        bottomPadding: Style.space(4)
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: strings.t(root.timer.mode === "work" ? "status.work" : "status.flash").arg(root.timeLeft)
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Button {
        width: parent.width
        readonly property int minutes: Math.floor(Engine.gameTime(root.timer) / 60000)   // two hours in a row at most
        enabled: minutes > 0
        opacity: enabled ? 1 : 0.45
        text: !enabled ? strings.t("game.used")
          : selected ? strings.t("game.add").arg(Commons.I18n.formatNumber(minutes))
          : minutes < 60 ? strings.t("game.part").arg(Commons.I18n.formatNumber(minutes))
          : strings.t("game")
        bordered: true
        selected: root.timer.mode === "game"
        foreground: root.bar ? root.bar.foreground : Commons.Color.popups.text
        onClicked: root.pick("game")
      }
      Button {
        readonly property int minutes: Engine.extraMinutes(root.timer)
        width: parent.width
        enabled: !root.timer.used   // once per countdown
        opacity: enabled ? 1 : 0.45
        text: enabled ? strings.tn("more", minutes).arg(Commons.I18n.formatNumber(minutes)) : strings.t("more.used")
        bordered: true
        foreground: root.bar ? root.bar.foreground : Commons.Color.popups.text
        onClicked: root.pick("more")
      }
      Button {
        width: parent.width
        text: strings.t("work")
        bordered: true
        selected: root.timer.mode === "work"
        foreground: root.bar ? root.bar.foreground : Commons.Color.popups.text
        onClicked: root.pick("work")
      }
    }
  }
}
