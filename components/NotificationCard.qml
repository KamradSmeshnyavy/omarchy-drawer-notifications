// Notification card. Pure presentational — no service, Notification, or
// ListModel references. The popup container drives lifetime; the history
// panel drives static rendering. Both use the same component.

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../NotificationLogic.js" as NotificationLogic
import "../dotmatrix" as DotMatrix

BorderSurface {
  id: root

  property string app: ""
  property string appIcon: ""
  property string summary: ""
  property string body: ""
  property string image: ""
  // Nerd Font glyph rendered in the icon slot when no real icon is set.
  // Used by omarchy-notification-send so user-action toasts (`Silenced
  // notifications` etc.) show their bell/lock/etc. glyph without leaking
  // into the summary text.
  property string glyph: ""
  // NotificationUrgency: Low=0, Normal=1, Critical=2 (upstream).
  property int urgency: 1
  property double timestamp: 0
  property int cornerRadius: 0
  // drawer: карточка внутри общей подложки — полупрозрачный фон, рамка невидима
  // (толщина та же, чтобы не сдвигалась вёрстка).
  property bool flat: false
  // dotmatrix: монохромная карточка #000000 с тонким контуром #2a2a2a и красным LED на critical.
  property bool dotmatrix: false
  // rumda (по мотивам mako из hexonide/rumda — только облик): песочная карточка светлым акцентом, коричневый
  // текст, рамка 2 px чуть темнее карточки, моноширинный Terminess.
  property bool sand: false
  // nier (по мотивам уведомлений Unit-3, samyns — MIT, widgets/Notifications.qml): бежевый лист NieR #d6cfb5 с рамкой
  // чернилами, полоса важности 3 px слева, шапка — плашка NOTICE / CRITICAL / INFO с японской подписью, имя приложения,
  // время и квадрат ✕; заголовок и текст чернилами, Share Tech Mono.
  property bool nier: false
  readonly property color nierAcc: urgency === 2 ? "#6e2a2a" : urgency === 0 ? "#7a7358" : "#463f2e"
  readonly property string nierFont: Qt.fontFamilies().indexOf("Share Tech Mono") !== -1 ? "Share Tech Mono" : "monospace"
  // space (по мотивам стиля Space из elifouts/Dotfiles, GPL-3.0): плашка HUD — фон темы 78 %, рамка акцентом 35 %,
  // черта 2 px акцентом слева, уголки 7 px; шапка «NOTICE // ПРИЛОЖЕНИЕ», время и ✕ капсом вразрядку.
  property bool hud: false
  // mono (райс Mono, по мотивам agridyne/dotfiles-dt — своё): та же HUD-шапка, но карточка его Control Station — тёмная
  // #1e1e20 с рамкой #38383a, без уголков и черты слева, белый вместо акцента
  property bool mono: false
  readonly property string hudFont: Qt.fontFamilies().indexOf("JetBrainsMono Nerd Font") !== -1 ? "JetBrainsMono Nerd Font" : "monospace"
  readonly property color hudAcc: mono ? "#f2f2f3" : urgency === 2 ? Commons.Color.urgent : Commons.Color.accent
  // crt (по мотивам стиля Retro из elifouts/Dotfiles, GPL-3.0; retro/notify-default.png): фон темы, рамка 1 px цветом
  // трубки на 45 %, Terminess, внизу «ПРИЛОЖЕНИЕ · ВРЕМЯ» тускло и полоска 3 px акцентом, тающая за 6 с (под мышью — стоит).
  property bool retro: false
  // modern (по мотивам стиля Modern из elifouts/Dotfiles; v2/notify-default.png): та же карточка с рамкой акцентом,
  // строкой «приложение · время» и тающей полоской, но шрифт Code New Roman и скругления стиля
  property bool modern: false
  readonly property string retroFont: modern ? (Qt.fontFamilies().indexOf("CodeNewRoman Nerd Font Propo") !== -1 ? "CodeNewRoman Nerd Font Propo" : "JetBrainsMono Nerd Font")
    : ["DotMatrix Term", "Terminess Nerd Font Mono"].find(f => Qt.fontFamilies().indexOf(f) !== -1) || "monospace"
  property real retroLeft: 1
  NumberAnimation on retroLeft { running: root.retro; paused: running && root.hovered; to: 0; duration: 6000 }
  readonly property string sandFont: ["DotMatrix Term", "Terminess Nerd Font"].find(f => Qt.fontFamilies().indexOf(f) !== -1) || "monospace"
  // quest (райс Quest, свой): окно-диалог ролевой игры — QuestWin, слева портрет в рамке (значок приложения, без него —
  // герой), сверху «ПРИЛОЖЕНИЕ · ВРЕМЯ» золотом курсора, заголовок, текст печатается по букве, в конце мигает ▼;
  // critical — рамка красным. Своя вёрстка вместо mainColumn.
  property bool quest: false
  QuestPal { id: qp }
  // room (райс Cozy Room, свой): записка на скотче — RoomNote с наклоном от времени (у каждой свой), значок приложения
  // наклеенной картинкой, «приложение · время», заголовок и текст чернилами бумаги; critical — красный скотч.
  property bool room: false
  RoomPal { id: rmp }
  // handheld (райс Handheld, свой): перевёрнутая плашка экрана консоли — фон цвета текста, мигающий «!» в клетке,
  // «ПРИЛОЖЕНИЕ · ВРЕМЯ», заголовок и текст цветом фона экрана; critical — рамка в два слоя.
  property bool handheld: false
  // fantasy (райс Fantasy, свой): пузырь-реплика фэнтези-консоли — светлое поле с хвостиком-ступенькой снизу слева,
  // рядом спрайт героя; приложение и время — красным, текст — цветом фона палитры; срочное — красная рамка
  property bool fantasy: false
  // angelos (райс AngelOS — порт angelOS by MixaDoDs, MIT): его же карточка (modules/notifications/NotificationCard.qml
  // из ~/.local/share/omarchy-angelos/shell) — компактное окно «приложение.exe» с тающей полоской; сюда ей отдаётся
  // объект как у его сервера уведомлений, закрыть / открыть — наши сигналы
  property bool angelos: false
  // bruteon (райс Bruteon — оболочка Darkkal44, GPL-3.0): его карточка (адаптер applets/notifications/BruteCard.qml в
  // ~/.local/share/omarchy-bruteon/shell) — клавиша с жёсткой тенью, значок в плитке, тающая полоска; тот же мост, что у angelos
  property bool bruteon: false
  // wired (райс Wired, своё): карточка как на дашборде Wired — WiredCard.qml рядом, тот же мост
  property bool wired: false
  // hex (райс HEX, свой): запись журнала «[+] 23:41 telegram: …» — HxCard.qml рядом, тот же мост
  property bool hex: false
  readonly property string riceCardUrl: hex ? Qt.resolvedUrl("HxCard.qml") : wired ? Qt.resolvedUrl("WiredCard.qml") : "file://" + Quickshell.env("HOME") + (bruteon
    ? "/.local/share/omarchy-bruteon/shell/applets/notifications/BruteCard.qml"
    : "/.local/share/omarchy-angelos/shell/modules/notifications/NotificationCard.qml")
  readonly property bool angReady: (angelos || bruteon || wired || hex) && angLoader.status === Loader.Ready
  FxPal { id: fxp }
  HhPal { id: hhp }
  property bool hhBlink: true
  Timer { interval: 500; repeat: true; running: root.handheld && root.visible; onTriggered: root.hhBlink = !root.hhBlink }
  readonly property real roomTilt: ((Math.floor(timestamp / 1000) % 7) - 3) * 0.6
  property int typed: 0
  readonly property string questText: sanitizedBody.length ? sanitizedBody : ""
  NumberAnimation on typed { running: root.quest && root.questText.length > 0; from: 0; to: root.questText.length; duration: Math.min(2400, root.questText.length * 28) }
  readonly property color ink: nier ? "#2e2a1f" : sand ? Qt.darker(Commons.Color.accent, 1.55) : Commons.Color.notifications.text

  // System monospace font injected by the container.
  property string fontFamily: ""

  readonly property bool hovered: hoverTracker.hovered

  signal closeRequested()
  signal cardClicked()
  // Prefer per-notification media/avatar data, then fall back to the app icon.
  // The `check` flag avoids Qt's missing-texture placeholder for unknown names.
  readonly property string smallIconSource: image.length > 0 ? image : iconSource(appIcon)
  readonly property bool hasGlyph: glyph.length > 0
  readonly property bool compactGlyph: NotificationLogic.shouldRenderCompactGlyph(glyph, smallIconSource, singleLineToast)
  readonly property bool hasSmallIcon: smallIconSource.length > 0
  readonly property bool summaryStartsWithGlyph: NotificationLogic.summaryStartsWithGlyph(summary)
  readonly property bool singleLineToast: sanitizedBody.length === 0
  readonly property bool collapseRedundantIcon: singleLineToast && !hasGlyph && summaryStartsWithGlyph
  readonly property string sanitizedBody: sanitizeBody(body)
  readonly property string styledBody: NotificationLogic.styledBody(body, app, appIcon)

  readonly property color dimColor: nier ? "#7a7358" : sand ? Qt.lighter(ink, 1.25) : Qt.darker(Commons.Color.notifications.text, 1.4)
  readonly property color bodyColor: nier ? "#463f2e" : sand ? ink : Qt.darker(Commons.Color.notifications.text, 1.15)
  readonly property color accentColor: urgency === 2 ? Commons.Color.urgent : (urgency === 0 ? dimColor : Commons.Color.notifications.countdown)
  readonly property var cardBorderSpec: Border.surfaceSpec("notifications", "border", Commons.Color.notifications.border, Math.max(1, Style.space(2)))

  function sanitizeBody(s) {
    return NotificationLogic.sanitizeBody(s, app, appIcon)
  }

  function iconSource(icon) {
    var value = String(icon || "")
    if (value.length === 0) return ""
    if (value.indexOf("file://") === 0 || value.indexOf("image://") === 0) return value
    if (value.charAt(0) === "/") return Util.fileUrl(value)
    return Quickshell.iconPath(value, true)
  }

  implicitWidth: Style.space(380)
  // Add vertical border insets so mainColumn (inset by border on top/left/right)
  // doesn't push content under the bottom edge.
  implicitHeight: angReady ? angLoader.item.implicitHeight || angLoader.item.height : fantasy ? Math.max(84, fxCol.implicitHeight + 46) : handheld ? Math.max(70, hhCol.implicitHeight + 28) : room ? Math.max(84, roomCol.implicitHeight + 40) : quest ? Math.max(96, questCol.implicitHeight + 34) : mainColumn.implicitHeight + borderTop + borderBottom
  radius: cornerRadius
  color: angReady || quest || room || handheld || fantasy ? "transparent" : mono ? Qt.rgba(0.118, 0.118, 0.125, 0.95) : retro ? Util.alpha(Commons.Color.background, 0.94) : hud ? Util.alpha(Commons.Color.background, 0.78) : nier ? "#d6cfb5" : dotmatrix ? DotMatrix.Palette.bg : sand ? Qt.tint(Commons.Color.accent, Qt.rgba(1, 1, 1, 0.45)) : (flat ? Util.alpha(Commons.Color.notifications.text, 0.06) : Commons.Color.notifications.background)
  borderSpec: angReady || quest || room || handheld || fantasy ? Border.flat("transparent", 0) : mono ? Border.flat(urgency === 2 ? Qt.rgba(1, 1, 1, 0.6) : Qt.color("#38383a"), 1) : retro ? Border.flat(Util.alpha(hudAcc, 0.45), 1) : hud ? Border.flat(Util.alpha(hudAcc, 0.35), 1) : nier ? Border.flat("#463f2e", 1) : dotmatrix
    ? Border.flat(hovered ? DotMatrix.Palette.muted : DotMatrix.Palette.line, 1)
    : sand ? Border.flat(hovered ? Qt.darker(Commons.Color.accent, 1.1) : Qt.tint(Commons.Color.accent, Qt.rgba(1, 1, 1, 0.22)), 2)
    : (flat ? ({ color: "transparent", widths: cardBorderSpec.widths, gradient: null }) : cardBorderSpec)
  clip: !angReady && !quest && !room && !handheld && !fantasy

  HoverHandler { id: hoverTracker }
  // angelos: его карточка
  Loader {
    id: angLoader
    active: root.angelos || root.bruteon || root.wired || root.hex
    width: parent.width
    readonly property var note: ({
      "id": root.timestamp, "appName": root.app, "summary": root.summary, "body": root.body, "image": root.image,
      "appIcon": root.appIcon, "urgency": root.urgency, "actions": [], "expireTimeout": -1, "hasInlineReply": false,
      "hints": ({}), "_close": function() { root.closeRequested() }, "_open": function() { root.cardClicked() }
    })
    Component.onCompleted: if (active) setSource(root.riceCardUrl, { "notification": note })
    onActiveChanged: if (active && !item) setSource(root.riceCardUrl, { "notification": note })
  }
  // fantasy: пузырь-реплика
  Item {
    visible: root.fantasy
    anchors.fill: parent
    Image { x: 4; y: parent.height - 40; width: 36; height: 36; source: fxp.sprite("hero"); smooth: false; fillMode: Image.PreserveAspectFit }
    Rectangle {
      id: fxBubble
      x: 44; width: parent.width - 44; height: parent.height - 12
      color: fxp.fg
      border.width: root.urgency === 2 ? 3 : 0; border.color: fxp.red
      antialiasing: false
    }
    // хвостик ступеньками к герою
    Rectangle { x: 52; y: fxBubble.height; width: 18; height: 4; color: fxp.fg; antialiasing: false }
    Rectangle { x: 48; y: fxBubble.height + 4; width: 12; height: 4; color: fxp.fg; antialiasing: false }
    Rectangle { x: 44; y: fxBubble.height + 8; width: 6; height: 4; color: fxp.fg; antialiasing: false }
    Column {
      id: fxCol
      x: 58; y: 12
      width: fxBubble.width - 44
      spacing: 5
      Text { width: parent.width; elide: Text.ElideRight; text: (root.app || "SYSTEM").toUpperCase() + (root.timestamp > 0 ? "  " + Qt.formatTime(new Date(root.timestamp), "HH:mm") : ""); color: fxp.red; font.family: fxp.title; font.pixelSize: 8 }
      Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: root.summary; color: fxp.bg; font.family: fxp.mono; font.pixelSize: 17; font.bold: true }
      Text { visible: root.sanitizedBody.length > 0; width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight; text: root.sanitizedBody; color: fxp.bg; font.family: fxp.mono; font.pixelSize: 14 }
    }
    Text {
      x: parent.width - 24; y: 8
      text: "✕"; color: fxClose.containsMouse ? fxp.red : fxp.alpha(fxp.bg, 0.55)
      font.family: fxp.mono; font.pixelSize: 15
      MouseArea { id: fxClose; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
    }
  }
  // handheld: перевёрнутая плашка и своя вёрстка
  Rectangle {
    visible: root.handheld
    anchors.fill: parent
    color: hhp.ink
    border.width: root.urgency === 2 ? 3 : 0; border.color: hhp.bg
    antialiasing: false
    Rectangle { x: 6; y: 6; width: parent.width - 12; height: parent.height - 12; color: "transparent"; border.width: 1; border.color: hhp.alpha(hhp.bg, 0.5); antialiasing: false }
    Rectangle {
      id: hhBang
      x: 14; y: 14; width: 30; height: 30
      color: root.hhBlink ? hhp.bg : "transparent"; border.width: 2; border.color: hhp.bg; antialiasing: false
      Text { anchors.centerIn: parent; text: "!"; color: root.hhBlink ? hhp.ink : hhp.bg; font.family: hhp.title; font.pixelSize: 16 }
    }
    Column {
      id: hhCol
      x: 56; y: 14
      width: parent.width - x - 30
      spacing: 4
      Text { width: parent.width; elide: Text.ElideRight; text: (root.app || "SYSTEM").toUpperCase() + (root.timestamp > 0 ? " · " + Qt.formatTime(new Date(root.timestamp), "HH:mm") : ""); color: hhp.alpha(hhp.bg, 0.7); font.family: hhp.title; font.pixelSize: 8 }
      Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: root.summary; color: hhp.bg; font.family: hhp.mono; font.pixelSize: 17; font.bold: true }
      Text { visible: root.sanitizedBody.length > 0; width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight; text: root.sanitizedBody; color: hhp.bg; font.family: hhp.mono; font.pixelSize: 14 }
    }
    Text {
      anchors.right: parent.right; anchors.rightMargin: 12; y: 10
      text: "✕"; color: hhClose.containsMouse ? hhp.bg : hhp.alpha(hhp.bg, 0.6)
      font.family: hhp.mono; font.pixelSize: 15
      MouseArea { id: hhClose; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
    }
  }
  // room: записка и своя вёрстка
  RoomNote {
    visible: root.room
    anchors.fill: parent
    anchors.margins: 8
    pal: rmp
    tilt: root.roomTilt
    pad: 12
    fill: root.hovered ? rmp.mix(rmp.paper, rmp.lamp, 0.12) : rmp.paper
    Rectangle {   // скотч важной — красный поверх обычного
      visible: root.urgency === 2
      width: 70; height: 16; y: -20
      anchors.horizontalCenter: parent.horizontalCenter
      color: rmp.alpha(rmp.red, 0.75); antialiasing: false
    }
    Rectangle {
      id: roomPic
      width: 44; height: 44; rotation: -4
      color: rmp.wood; border.width: 1; border.color: rmp.ink; antialiasing: false
      Image {
        anchors.fill: parent; anchors.margins: 5
        source: root.hasSmallIcon ? root.smallIconSource : rmp.sprite("note")
        smooth: root.hasSmallIcon
        fillMode: Image.PreserveAspectFit
      }
    }
    Column {
      id: roomCol
      x: roomPic.width + 12
      width: parent.width - x - 20
      spacing: 3
      Text {
        width: parent.width; elide: Text.ElideRight
        text: (root.app || "записка") + (root.timestamp > 0 ? " · " + Qt.formatTime(new Date(root.timestamp), "HH:mm") : "")
        color: root.urgency === 2 ? rmp.red : rmp.alpha(rmp.paperink, 0.6)
        font.family: rmp.font; font.pixelSize: 13
      }
      Text {
        width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
        text: root.summary
        color: rmp.paperink
        font.family: rmp.font; font.pixelSize: 18; font.bold: true
      }
      Text {
        visible: root.sanitizedBody.length > 0
        width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight
        text: root.sanitizedBody
        color: rmp.paperink
        font.family: rmp.font; font.pixelSize: 15
      }
    }
    Text {
      anchors.right: parent.right; anchors.top: parent.top
      text: "✕"
      color: roomClose.containsMouse ? rmp.red : rmp.alpha(rmp.paperink, 0.5)
      font.family: rmp.font; font.pixelSize: 15
      MouseArea { id: roomClose; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
    }
  }
  // quest: окно-диалог и своя вёрстка
  QuestWin {
    visible: root.quest
    anchors.fill: parent
    pal: qp
    pad: 0
    lit: root.hovered
    Rectangle { visible: root.urgency === 2; anchors.fill: parent; anchors.margins: -3; color: "transparent"; border.width: 2; border.color: qp.red; radius: qp.radius; antialiasing: false }
  }
  Item {
    visible: root.quest
    anchors.fill: parent
    anchors.margins: 14
    z: 4
    Rectangle {
      id: questPortrait
      width: 60; height: 60
      color: qp.alpha(qp.ink, 0.45); border.width: 2; border.color: qp.frame2; antialiasing: false
      Image {
        anchors.fill: parent; anchors.margins: 6
        source: root.hasSmallIcon ? root.smallIconSource : qp.sprite("hero")
        smooth: root.hasSmallIcon
        fillMode: Image.PreserveAspectFit
        sourceSize.width: root.hasSmallIcon ? 24 : 16
      }
    }
    Column {
      id: questCol
      x: questPortrait.width + 14
      width: parent.width - x - 18
      spacing: 6
      Text {
        width: parent.width; elide: Text.ElideRight
        text: (root.app || "весть").toUpperCase() + (root.timestamp > 0 ? " · " + Qt.formatTime(new Date(root.timestamp), "HH:mm") : "")
        color: root.urgency === 2 ? qp.red : qp.hi
        font.family: qp.font(8); font.pixelSize: qp.size(8)
      }
      Text {
        width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
        text: root.summary
        color: qp.text
        font.family: qp.body; font.pixelSize: 18; font.bold: true
      }
      Text {
        visible: root.questText.length > 0
        width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight
        text: root.questText.slice(0, root.typed) + (root.typed >= root.questText.length && questBlink.on ? " ▼" : "  ")
        color: qp.text
        font.family: qp.body; font.pixelSize: 16
        Timer { id: questBlink; property bool on: true; interval: 500; repeat: true; running: root.quest && root.visible; onTriggered: on = !on }
      }
    }
    Text {
      anchors.right: parent.right; anchors.top: parent.top
      text: "✕"
      color: questClose.containsMouse ? qp.hi : qp.dim
      font.family: qp.body; font.pixelSize: 16
      MouseArea { id: questClose; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
    }
  }
  Rectangle { visible: root.nier; x: 1; y: 1; width: 3; height: root.height - 2; color: root.nierAcc; z: 5 }
  // crt: полоска-таймер акцентом внизу
  Rectangle { visible: root.retro; x: root.modern ? 22 : 10; y: root.height - (root.modern ? 10 : 8); width: (root.width - (root.modern ? 44 : 20)) * root.retroLeft; height: 3; radius: root.modern ? 1.5 : 0; color: root.hudAcc; z: 5 }
  // space: черта акцентом слева и уголки
  Rectangle { visible: root.hud && !root.mono; x: 0; y: 7; width: 2; height: root.height - 7; color: root.hudAcc; z: 5 }
  Repeater {
    model: root.hud && !root.mono ? 4 : 0
    Item {
      required property int index
      z: 6
      x: index % 2 ? root.width - 7 : 0
      y: index > 1 ? root.height - 7 : 0
      width: 7; height: 7
      Rectangle { width: 7; height: 1; y: parent.index > 1 ? 6 : 0; color: root.hudAcc }
      Rectangle { width: 1; height: 7; x: parent.index % 2 ? 6 : 0; color: root.hudAcc }
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: function(mouse) {
      if (mouse.button === Qt.RightButton) {
        root.closeRequested()
      } else {
        root.cardClicked()
      }
    }
  }

  ColumnLayout {
    id: mainColumn
    visible: !root.angReady && !root.quest && !root.room && !root.handheld && !root.fantasy
    // Inset by the card border so the content doesn't paint over the card's
    // outer border.
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: root.borderTop
    anchors.leftMargin: root.borderLeft
    anchors.rightMargin: root.borderRight
    spacing: 0

    // nier: шапка — плашка важности, японская подпись, приложение, время, квадрат ✕
    RowLayout {
      visible: root.nier
      Layout.fillWidth: true
      Layout.leftMargin: Style.space(16)
      Layout.rightMargin: Style.space(10)
      Layout.topMargin: Style.space(10)
      spacing: 8
      Rectangle {
        Layout.preferredWidth: nierTag.implicitWidth + 10
        Layout.preferredHeight: 14
        color: root.nierAcc
        Text { id: nierTag; anchors.centerIn: parent; text: root.urgency === 2 ? "CRITICAL" : root.urgency === 0 ? "INFO" : "NOTICE"; color: "#d6cfb5"; font.family: root.nierFont; font.pixelSize: 8; font.letterSpacing: 2 }
      }
      Text { text: root.urgency === 2 ? "緊急" : root.urgency === 0 ? "情報" : "通知"; color: "#7a7358"; font.pixelSize: 9 }
      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        elide: Text.ElideRight
        text: (root.app.length > 0 ? root.app : "SYSTEM").toUpperCase()
        color: "#7a7358"; font.family: root.nierFont; font.pixelSize: 8; font.letterSpacing: 2
      }
      Text { text: root.timestamp > 0 ? Qt.formatTime(new Date(root.timestamp), "HH:mm") : ""; color: "#7a7358"; font.family: root.nierFont; font.pixelSize: 8; font.letterSpacing: 1 }
      Rectangle {
        Layout.preferredWidth: 16; Layout.preferredHeight: 16
        color: nierClose.containsMouse ? root.nierAcc : "transparent"
        border.color: "#463f2e"; border.width: 1
        Text { anchors.centerIn: parent; text: "✕"; color: nierClose.containsMouse ? "#d6cfb5" : "#463f2e"; font.family: root.nierFont; font.pixelSize: 9 }
        MouseArea { id: nierClose; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
      }
    }

    // space: шапка HUD
    RowLayout {
      visible: root.hud
      Layout.fillWidth: true
      Layout.leftMargin: Style.space(14)
      Layout.rightMargin: Style.space(10)
      Layout.topMargin: Style.space(9)
      spacing: 8
      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        elide: Text.ElideRight
        text: (root.urgency === 2 ? "CRITICAL" : root.urgency === 0 ? "INFO" : "NOTICE") + "  //  " + (root.app.length > 0 ? root.app : "SYSTEM").toUpperCase()
        color: Util.alpha(root.hudAcc, 0.85); font.family: root.hudFont; font.pixelSize: 9; font.letterSpacing: 1.6
      }
      Text { text: root.timestamp > 0 ? Qt.formatTime(new Date(root.timestamp), "HH:mm") : ""; color: Util.alpha(Commons.Color.foreground, 0.45); font.family: root.hudFont; font.pixelSize: 9; font.letterSpacing: 1.6 }
      Text {
        text: "✕"
        color: hudClose.containsMouse ? root.hudAcc : Util.alpha(Commons.Color.foreground, 0.5)
        font.family: root.hudFont; font.pixelSize: 10
        MouseArea { id: hudClose; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
      }
    }

    // DOT-MATRIX metadata header: 6x6 red LED on critical, monochrome app icon, uppercase Space Mono app name, close glyph.
    RowLayout {
      visible: root.dotmatrix
      Layout.fillWidth: true
      Layout.leftMargin: Style.space(14)
      Layout.rightMargin: Style.space(12)
      Layout.topMargin: Style.space(12)
      spacing: 8

      Rectangle {
        visible: root.urgency === 2
        Layout.preferredWidth: 6
        Layout.preferredHeight: 6
        radius: 3
        color: DotMatrix.Palette.danger
      }

      Image {
        id: dotmatrixAppIcon
        readonly property string src: root.iconSource(root.appIcon)
        visible: src.length > 0 && status !== Image.Error
        Layout.preferredWidth: 15
        Layout.preferredHeight: 15
        source: src
        sourceSize.width: 30
        sourceSize.height: 30
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        layer.enabled: true
        layer.effect: MultiEffect {
          saturation: -1
          brightness: -0.05
        }
      }

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        elide: Text.ElideRight
        text: (root.app.length > 0 ? root.app : "NOTICE").toUpperCase()
        font.family: DotMatrix.Palette.fontMono
        font.pixelSize: 10
        font.letterSpacing: 1.6
        color: DotMatrix.Palette.muted
      }

      Text {
        textFormat: Text.PlainText
        text: String.fromCodePoint(0xF0156)
        font.family: DotMatrix.Palette.fontIcon
        font.pixelSize: 13
        color: closeArea.containsMouse ? DotMatrix.Palette.fg : DotMatrix.Palette.muted

        MouseArea {
          id: closeArea
          anchors.fill: parent
          anchors.margins: -6
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.closeRequested()
        }
      }
    }

    // Text content.
    RowLayout {
      Layout.fillWidth: true
      Layout.leftMargin: Style.space(root.dotmatrix || root.hud ? 14 : 12)
      Layout.rightMargin: Style.space(12)
      Layout.topMargin: root.dotmatrix || root.hud ? Style.space(6) : (root.singleLineToast ? Style.space(7) : Style.space(10))
      Layout.bottomMargin: root.dotmatrix || root.retro ? Style.space(14) : (root.singleLineToast ? Style.space(7) : Style.space(10))
      spacing: root.collapseRedundantIcon ? 0 : (root.compactGlyph ? Style.space(8) : Style.space(12))

      Item {
        id: smallIconSlot
        Layout.preferredWidth: visible ? Style.space(40) : 0
        Layout.preferredHeight: visible ? Style.space(40) : 0
        Layout.alignment: Qt.AlignVCenter
        // Hide the slot when the icon failed to resolve (themed-icon name
        // not in the user's icon theme) AND we don't have a glyph fallback
        // — prevents rendering Qt's pink broken-image placeholder.
        visible: (!root.dotmatrix || root.image.length > 0 || (root.hasGlyph && !root.compactGlyph))
          && !root.collapseRedundantIcon && !root.compactGlyph && (root.hasSmallIcon || root.hasGlyph)
          && (root.hasGlyph || smallIconImage.status !== Image.Error)

        Image {
          id: smallIconImage
          anchors.fill: parent
          source: root.smallIconSource
          sourceSize.width: smallIconSlot.width * Screen.devicePixelRatio
          sourceSize.height: smallIconSlot.height * Screen.devicePixelRatio
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          smooth: true
          visible: !root.hasGlyph || smallIconImage.status === Image.Ready
          layer.enabled: root.dotmatrix
          layer.effect: MultiEffect {
            saturation: -1
          }
        }

        // Glyph fallback (Nerd Font character) when no image icon is
        // available. Used by omarchy-notification-send's `-g` flag.
        Text {
          textFormat: Text.PlainText
          anchors.centerIn: parent
          visible: root.hasGlyph && smallIconImage.status !== Image.Ready
          text: root.glyph
          color: root.dotmatrix ? DotMatrix.Palette.fg : root.ink
          font.family: root.fontFamily
          font.pixelSize: Style.font.displayLarge
        }
      }

      Text {
        textFormat: Text.PlainText
        Layout.alignment: Qt.AlignVCenter
        visible: root.compactGlyph
        text: root.glyph
        color: root.dotmatrix ? DotMatrix.Palette.fg : root.ink
        font.family: root.fontFamily
        font.pixelSize: Style.font.icon
      }

      ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: Style.space(2)

        Text {
          // The spec defines the summary as a single line of plain text, so
          // AutoText could only ever promote a hostile string to rich text.
          // The body below is StyledText on purpose — see Service.qml's
          // bodyMarkupSupported — and is stripped in NotificationLogic.
          textFormat: Text.PlainText
          Layout.fillWidth: true
          visible: root.summary.length > 0
          text: root.summary
          font.family: root.dotmatrix ? DotMatrix.Palette.fontTitle : root.nier ? root.nierFont : root.retro ? root.retroFont : root.hud ? root.hudFont : root.sand ? root.sandFont : "Liberation Sans"
          color: root.dotmatrix ? DotMatrix.Palette.fg : root.ink
          font.pixelSize: root.dotmatrix ? (DotMatrix.Palette.dotLayer ? 17 : 15) : Style.font.title
          font.weight: root.dotmatrix ? DotMatrix.Palette.titleWeight(Font.Medium) : Font.Bold
          wrapMode: Text.WordWrap
          elide: Text.ElideRight
          maximumLineCount: 2
        }

        Text {
          Layout.fillWidth: true
          Layout.topMargin: Style.space(2)
          visible: root.sanitizedBody.length > 0
          text: root.styledBody
          textFormat: Text.StyledText
          font.family: root.dotmatrix ? DotMatrix.Palette.fontSans : root.nier ? root.nierFont : root.retro ? root.retroFont : root.hud ? root.hudFont : root.sand ? root.sandFont : "Liberation Sans"
          color: root.dotmatrix ? DotMatrix.Palette.dim : root.bodyColor
          font.pixelSize: root.dotmatrix ? 13 : Style.font.title
          wrapMode: Text.WordWrap
          elide: Text.ElideRight
          maximumLineCount: 3
        }
        // crt: «ПРИЛОЖЕНИЕ · ВРЕМЯ» тускло
        Text {
          Layout.fillWidth: true
          visible: root.retro
          text: (root.app.length > 0 ? root.app : "system") + "  ·  " + (root.timestamp > 0 ? Qt.formatTime(new Date(root.timestamp), "HH:mm") : "now")
          font.family: root.retroFont
          font.pixelSize: 12
          color: Util.alpha(Commons.Color.foreground, 0.5)
          elide: Text.ElideRight
        }
      }
    }
  }

}
