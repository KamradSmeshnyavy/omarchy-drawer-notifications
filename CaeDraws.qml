import QtQuick
import Quickshell
import Quickshell.Io
import "NotificationLogic.js" as NotificationLogic

// Райс Caelestia: тосты рисует его оболочка (omarchy-rices/caelestia/shell — modules/notifications), а сервер, «Не
// беспокоить», история и файлы остаются здесь. Протокол — из omacale (AyushKr2003, GPL-3.0, scripts/notif-popups):
//   • бар Caelestia, загрузившись, пишет заявку $XDG_RUNTIME_DIR/caelestia-notifs-claim.json {pid, popups};
//   • пока pid в ней — этот процесс, у нашего окна тостов нет экранов (draws), а время жизни ведёт этот файл;
//   • в файл тоста дописывается deadline — по нему Caelestia рисует кольцо отсчёта.
// Бар выгрузился, упал или выбран другой райс — заявки нет, и через секунду тосты снова рисует этот плагин.
Item {
  id: root

  required property var service
  readonly property string marker: "caelestia:headless-popups v4"
  readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") || ""
  property bool draws: false

  function checkClaim() {
    var on = false
    if (claim.path !== "") {
      try {
        claim.reload()
        claim.waitForJob()
        var c = JSON.parse(claim.text())
        on = !!c && c.pid === Quickshell.processId && c.popups === true
      } catch (e) {
        on = false
      }
    }
    if (on === draws) return
    if (!on) setPaused(false)
    draws = on
  }
  // Таймер, а не слежение: за файлом, которого ещё нет (после загрузки системы), inotify не следит.
  Timer {
    interval: 1000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.checkClaim()
  }
  FileView {
    id: claim
    path: root.runtime === "" ? "" : root.runtime + "/caelestia-notifs-claim.json"
    blockLoading: true
    printErrors: false
  }

  // ── время жизни ──
  property bool paused: false
  property real pausedAt: 0
  // срок и «подпись» текста по ключу тоста (имя его файла): новый текст — новый отсчёт
  property var clocks: ({})
  function signatureOf(row) { return [row.summary, row.body, row.image].join("\u0000") }

  function deadlineOf(row, key) {
    var sig = signatureOf(row), c = clocks[key]
    if (c && c.sig === sig) return c.deadline
    var d = service.durationFor(row.urgency, row.expireTimeout)
    var deadline = d > 0 ? Date.now() + d : 0
    clocks[key] = { sig: sig, deadline: deadline }
    if (deadline > 0) writeDeadline(row, deadline)
    return deadline
  }
  function writeDeadline(row, deadline) {
    var entry = { id: row.id, originalId: row.originalId, timestamp: row.timestamp, deadline: deadline }
    var roles = NotificationLogic.popupRoles()
    for (var i = 0; i < roles.length; i++) entry[roles[i]] = row[roles[i]]
    service.persistPopupFile(entry)
  }
  function indexOfKey(key) {
    var m = service.popupModel
    for (var i = 0; i < m.count; i++) if (NotificationLogic.imageStem(m.get(i)) === String(key || "")) return i
    return -1
  }
  function setPaused(on) {
    if (!!on === paused) return
    if (on) { paused = true; pausedAt = Date.now(); return }
    var elapsed = Math.max(0, Date.now() - pausedAt), m = service.popupModel
    paused = false
    for (var i = 0; i < m.count; i++) {
      var row = m.get(i), c = clocks[NotificationLogic.imageStem(row)]
      if (!c || c.deadline <= 0) continue
      c.deadline += elapsed
      writeDeadline(row, c.deadline)
    }
  }
  function sweep() {
    var now = Date.now(), seen = {}, m = service.popupModel
    for (var i = m.count - 1; i >= 0; i--) {
      var row = m.get(i), key = NotificationLogic.imageStem(row)
      seen[key] = true
      var deadline = deadlineOf(row, key)
      if (deadline > 0 && now >= deadline) { delete clocks[key]; service.expirePopup(i) }
    }
    for (var k in clocks) if (!seen[k]) delete clocks[k]
  }
  Timer {
    interval: 200
    repeat: true
    running: root.draws && root.service.popupModel.count > 0 && !root.paused
    triggeredOnStart: true
    onTriggered: root.sweep()
  }
  // Паузу ставит наведение в Caelestia; если её бар пропал посреди наведения — снять самим.
  Timer { interval: 60000; running: root.paused; onTriggered: root.setPaused(false) }
}
