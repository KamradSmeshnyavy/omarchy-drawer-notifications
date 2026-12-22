import QtQuick
import Quickshell

// hex: уведомление райса HEX — запись журнала: «[+] 23:41 telegram: заголовок», ниже с отступом текст; срочное — «[!]»
// тревожным цветом, тихое — «[*]» тусклым. Записи стоят вплотную, как `tail -f`. Заголовок проступает через
// шестнадцатеричные цифры, под мышью появляется «[x]». Картинка — только своя у уведомления (аватар, снимок), справа.
// Подключается мостом angLoader в NotificationCard.qml: клик — открыть, [x] — закрыть.
Item {
  id: c
  property var notification: ({})
  readonly property var n: notification || ({})
  HxPal { id: pal }

  readonly property int urgency: Number(n.urgency)
  readonly property string mark: urgency === 2 ? "[!]" : urgency === 0 ? "[*]" : "[+]"
  readonly property color tint: urgency === 2 ? pal.alert : urgency === 0 ? pal.dim : pal.okay
  readonly property string stamp: Qt.formatTime(n.id > 0 ? new Date(n.id) : new Date(), "HH:mm")
  readonly property string app: String(n.appName || "system").toLowerCase()
  readonly property string pic: { var s = String(n.image || ""); return s.indexOf("/") === 0 ? "file://" + s : s }
  readonly property string body: plain(n.body)
  function plain(s) {
    return String(s || "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
      .replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim()
  }
  function esc(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }
  // строка кусками своего цвета; k — ход расшифровки
  function entry(k) {
    var parts = [[mark, tint], [" " + stamp + " ", pal.dim], [app + ": ", pal.accent], [String(n.summary || "").replace(/\s+/g, " "), pal.bright]]
    var all = Array.from(pal.scramble(parts.map(p => p[0]).join(""), k, "")), at = 0, out = ""
    for (var i = 0; i < parts.length; i++) {
      var len = Array.from(parts[i][0]).length
      out += "<font color=\"" + parts[i][1] + "\">" + esc(all.slice(at, at + len).join("")) + "</font>"
      at += len
    }
    return out
  }
  property real k: 0
  NumberAnimation on k { from: 0; to: 1; duration: 380 }

  implicitHeight: Math.max(col.implicitHeight, shot.visible ? shot.height : 0) + 16
  height: implicitHeight

  Rectangle {
    anchors.fill: parent
    color: hov.hovered ? pal.mix(pal.panel, pal.accent, 0.08) : pal.panel
    border { width: 1; color: c.urgency === 2 ? pal.alert : pal.line }
    Rectangle { width: 2; height: parent.height; color: c.tint }
  }
  HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: if (!xh.hovered && c.n._open) c.n._open() }

  TextMetrics { id: ch; font.family: pal.font; font.pixelSize: pal.size; text: "0" }
  Column {
    id: col
    x: 12; y: 8
    width: parent.width - 24 - (shot.visible ? shot.width + 10 : 0)
    spacing: 3
    Item {
      width: parent.width; height: full.height
      component Line: Text {
        width: col.width
        textFormat: Text.StyledText; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
        font.family: pal.font; font.pixelSize: pal.size
      }
      // высота — сразу по готовой строке: пока идёт расшифровка, карточка не дёргается
      Line { id: full; text: c.entry(1); visible: c.k >= 1 || pal.decode === "off" }
      Line { height: full.height; clip: true; visible: !full.visible; text: visible ? c.entry(c.k) : "" }
    }
    Text {
      visible: c.body !== ""
      x: ch.advanceWidth * 4; width: parent.width - x
      text: c.body
      textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
      color: c.urgency === 0 ? pal.dim : pal.fg
      font.family: pal.font; font.pixelSize: pal.size
    }
  }
  Image {
    id: shot
    visible: c.pic !== "" && status === Image.Ready
    anchors { right: parent.right; rightMargin: 12 }
    y: 8; width: 44; height: 44
    sourceSize: Qt.size(88, 88)
    source: c.pic
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
  }
  Rectangle {
    visible: hov.hovered
    anchors { right: parent.right; top: parent.top; margins: 1 }
    width: close.width + 12; height: close.height + 8
    color: pal.panel
    Text {
      id: close
      anchors.centerIn: parent
      text: "[x]"; color: xh.hovered ? pal.alert : pal.dim
      font.family: pal.font; font.pixelSize: pal.size
    }
    HoverHandler { id: xh; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: if (c.n._close) c.n._close() }
  }
}
