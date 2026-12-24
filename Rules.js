// The rules of the Get to Work timer, with no clock, screen or sound of their own. All times are milliseconds.
// A state is { mode, left, used, flashLeft, step, asks, played, worked, line, seen }:
//   mode       "slack", "game" or "work"
//   left       time left in the mode
//   used       "more minutes" was clicked: it works once per countdown, and that countdown gives no warning
//   flashLeft  time left of the flash, 0 when it isn't flashing
//   step       flashes in this round: each makes the next countdown shorter. A round starts at sign-in, after its
//              last flash, and after a full work hour
//   asks       "more minutes" clicks in this round: each makes the next one smaller
//   played     time spent in game mode since the last full work hour, long break or sign-in
//   worked     time spent in the current work session
//   line       which of the LINES texts (and sounds) the flash uses, from 1
//   seen       the lines used since all of them last had their turn

var MINUTE = 60000
var COUNTDOWNS = [15, 10, 5]  // minutes of a countdown, flash by flash; after the last one a new round starts
var EXTRA = [15, 10, 5]       // minutes "more minutes" adds, click by click; the last one repeats
var HOUR = 60 * MINUTE
var FLASH = 12000
var AWAY = 30 * MINUTE        // away longer than this: a fresh countdown
var WARN_AT = MINUTE          // the warning shows with a minute left...
var WARN_FOR = 8000           // ...for this long
var GAME_MAX = 2 * HOUR       // game time allowed in a row
var LINES = 6                 // texts in i18n: line.1 to line.6
var MAX_LEFT = 24 * HOUR

function fresh() {
  return { mode: "slack", left: COUNTDOWNS[0] * MINUTE, used: false, flashLeft: 0, step: 0, asks: 0, played: 0, worked: 0, line: 1, seen: [] }
}

function copy(s) {
  return { mode: s.mode, left: s.left, used: s.used, flashLeft: s.flashLeft, step: s.step, asks: s.asks,
    played: s.played, worked: s.worked, line: s.line, seen: s.seen }
}

// A new countdown, as long as the flashes so far allow.
function newCountdown(s) {
  var n = fresh()
  n.step = s.step
  n.asks = s.asks
  n.played = s.played
  n.line = s.line
  n.seen = s.seen
  n.left = COUNTDOWNS[n.step] * MINUTE
  return n
}

function extraMinutes(s) { return EXTRA[s.asks] }

// A random line for the flash; none comes again before all had their turn, and never the same one twice in a row.
function nextLine(n) {
  var seen = n.seen.length < LINES ? n.seen : [n.line]
  var left = []
  for (var i = 1; i <= LINES; i++) if (seen.indexOf(i) < 0) left.push(i)
  n.line = left[Math.floor(Math.random() * left.length)]
  n.seen = n.seen.length < LINES ? seen.concat([n.line]) : [n.line]
}

function tick(s, dt) {
  if (!(dt > 0)) return s
  var n = copy(s)
  if (n.flashLeft > 0) {
    n.flashLeft = Math.max(0, n.flashLeft - dt)
    if (n.flashLeft > 0) return n
    n.step++
    if (n.step >= COUNTDOWNS.length) n.step = n.asks = 0
    return newCountdown(n)
  }
  n.left -= dt
  if (n.mode === "work") {
    n.worked += dt
    if (n.worked >= HOUR) n.step = n.asks = n.played = 0
    return n.left > 0 ? n : newCountdown(n)
  }
  if (n.mode === "game") n.played += dt
  if (n.left <= 0) {
    n.left = 0
    n.flashLeft = FLASH
    nextLine(n)
  }
  return n
}

// Back from the lock screen, screensaver or sleep. A long break makes the countdown 15 minutes again and
// allows games again, but leaves the extra minutes as they were. A flash that was cut short still plays to its end.
function back(s, away) {
  if (s.flashLeft > 0 || !(away > AWAY)) return s
  var n = newCountdown(s)
  n.step = n.played = 0
  n.left = COUNTDOWNS[0] * MINUTE
  return n
}

// The three buttons. None of them gets you out of a flash.
// How much one more click on the game button gives: an hour, or what is left of the two. Time played counts, not
// clicks, so going to work and back gives nothing new.
function gameTime(s) {
  var room = GAME_MAX - s.played - (s.mode === "game" ? s.left : 0)
  return room >= MINUTE ? Math.min(HOUR, room) : 0
}
function game(s) {
  var time = gameTime(s)
  if (s.flashLeft > 0 || time === 0) return s
  var running = s.mode === "game"
  var n = running ? copy(s) : newCountdown(s)
  n.mode = "game"
  n.left = running ? s.left + time : time
  return n
}
function more(s) {
  if (s.flashLeft > 0 || s.used) return s
  var n = copy(s)
  n.left = Math.min(MAX_LEFT, n.left + extraMinutes(s) * MINUTE)
  n.asks = Math.min(EXTRA.length - 1, n.asks + 1)
  n.used = true
  return n
}
function work(s) {
  if (s.flashLeft > 0) return s
  if (s.mode !== "work") {
    var n = newCountdown(s)
    n.mode = "work"
    n.left = HOUR
    return n
  }
  var again = copy(s)
  again.left = Math.max(HOUR, again.left)
  return again
}

function warning(s) {
  return s.flashLeft <= 0 && s.mode !== "work" && !s.used && s.left <= WARN_AT && s.left > WARN_AT - WARN_FOR
}

function clock(ms) {
  var t = Math.max(0, Math.ceil(ms / 1000))
  var h = Math.floor(t / 3600), m = Math.floor((t % 3600) / 60), sec = t % 60
  function pad(n) { return n < 10 ? "0" + n : String(n) }
  return h > 0 ? h + ":" + pad(m) + ":" + pad(sec) : pad(m) + ":" + pad(sec)
}

function save(s, session) {
  return JSON.stringify({ session: session, mode: s.mode, left: Math.round(s.left), used: s.used,
    flashLeft: Math.round(s.flashLeft), step: s.step, asks: s.asks, played: Math.round(s.played), worked: Math.round(s.worked),
    line: s.line, seen: s.seen }) + "\n"
}

// The saved state if it belongs to this sign-in and makes sense, else a fresh countdown.
function load(text, session) {
  var o
  try { o = JSON.parse(text) } catch (e) { return fresh() }
  function within(v, max) { return typeof v === "number" && isFinite(v) && v >= 0 && v <= max }
  if (!o || o.session !== session || ["slack", "game", "work"].indexOf(o.mode) < 0
      || !within(o.left, MAX_LEFT) || !within(o.flashLeft, FLASH) || !within(o.worked, Number.MAX_VALUE)
      || !within(o.step, COUNTDOWNS.length - 1) || o.step % 1 !== 0
      || !within(o.asks, EXTRA.length - 1) || o.asks % 1 !== 0) return fresh()
  function isLine(v) { return within(v, LINES) && v >= 1 && v % 1 === 0 }
  var seen = Array.isArray(o.seen) && o.seen.length <= LINES && o.seen.every(isLine) ? o.seen : []
  return { mode: o.mode, left: o.left, used: o.used === true, flashLeft: o.flashLeft, step: o.step, asks: o.asks,
    played: within(o.played, Number.MAX_VALUE) ? o.played : 0,
    worked: o.worked, line: isLine(o.line) ? o.line : 1, seen: seen }
}
