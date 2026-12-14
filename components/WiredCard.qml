import QtQuick
import Quickshell
import Quickshell.Io

// wired: карточка уведомления райса Wired (своё, как карточки дашборда Wired) — через мост angLoader в NotificationCard.qml.
// base 95 %, рамка highlight_med (у срочных — love), сверху «приложение» в love и «[ node 04 ]», ниже значок, заголовок,
// текст (до трёх строк) тусклее; клик — открыть, «×» — закрыть. CaskaydiaCove, цвета — роли палитры темы (wired.json).
Item {
  id: c
  property var notification: ({})
  readonly property var n: notification || ({})
  implicitHeight: col.implicitHeight + 24
  height: implicitHeight

  property var roles: ({})
  FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/wired.json"
    printErrors: false
    onLoaded: { try { c.roles = JSON.parse(text()).roles || {} } catch (e) { c.roles = {} } }
  }
  function role(k) {
    var fb = { base: "#191724", love: "#eb6f92", text: "#e0def4", subtle: "#908caa", muted: "#6e6a86",
               highlight_med: "#403d52", surface: "#1f1d2e" }
    return roles[k] || fb[k] || "#ffffff"
  }
  function alpha(col, a) { var q = Qt.color(col); return Qt.rgba(q.r, q.g, q.b, a) }
  readonly property string font: "CaskaydiaCove Nerd Font"
  readonly property string iconSrc: {
    var img = String(n.image || "")
    if (img) return img.indexOf("/") === 0 ? "file://" + img : img
    var ic = String(n.appIcon || "")
    return ic ? (ic.indexOf("/") === 0 ? "file://" + ic : Quickshell.iconPath(ic, true)) : ""
  }

  Rectangle {
    anchors.fill: parent
    radius: 6
    color: c.alpha(c.role("base"), 0.95)
    border.width: 1
    border.color: Number(c.n.urgency) === 2 ? c.role("love") : hov.hovered ? c.role("subtle") : c.role("highlight_med")
  }
  HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: if (c.n._open) c.n._open() }

  Column {
    id: col
    x: 14; y: 12; width: parent.width - 28
    spacing: 6
    Item {
      width: parent.width; height: 18
      Text {
        text: String(c.n.appName || "notify").toLowerCase()
        color: c.role("love"); font.family: c.font; font.pixelSize: 12
      }
      Row {
        anchors.right: parent.right
        spacing: 10
        Text { text: "[ node 04 ]"; color: c.role("muted"); font.family: c.font; font.pixelSize: 12 }
        Text {
          text: "×"; color: xh.hovered ? c.role("love") : c.role("subtle"); font.family: c.font; font.pixelSize: 14
          HoverHandler { id: xh; cursorShape: Qt.PointingHandCursor }
          TapHandler { onTapped: if (c.n._close) c.n._close() }
        }
      }
    }
    Row {
      width: parent.width
      spacing: 12
      Image {
        id: ic
        visible: c.iconSrc !== "" && status !== Image.Error
        width: visible ? 32 : 0; height: 32
        sourceSize: Qt.size(64, 64)
        source: c.iconSrc
        fillMode: Image.PreserveAspectFit
        asynchronous: true
      }
      Column {
        width: parent.width - ic.width - (ic.visible ? 12 : 0)
        spacing: 3
        Text {
          width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
          text: String(c.n.summary || ""); color: c.role("text"); font.family: c.font; font.pixelSize: 14
        }
        Text {
          visible: text.length > 0
          width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
          text: String(c.n.body || "").replace(/<[^>]*>/g, "")
          color: c.role("subtle"); font.family: c.font; font.pixelSize: 12
        }
      }
    }
  }
}
