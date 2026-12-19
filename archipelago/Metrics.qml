import QtQuick
import Quickshell.Io

// The readings the tides fill with, as 0..1 levels. One instance for the
// whole bar; it samples only while some island shows a tide, and reads
// /proc and /sys directly, so it starts no processes after the first
// thermal-zone lookup.
QtObject {
  id: metrics

  property bool active: false
  property int intervalMs: 2000

  property real cpu: 0
  property real memory: 0
  // Degrees Celsius, and as a level between 40 °C (empty) and 95 °C (full).
  property real tempC: 0
  readonly property real temp: tempC > 0 ? Math.max(0, Math.min(1, (tempC - 40) / 55)) : 0
  property real memoryUsedGiB: 0
  property real memoryTotalGiB: 0

  property var _previous: null
  property string tempPath: ""

  function level(name) {
    if (name === "cpu") return cpu
    if (name === "memory") return memory
    if (name === "temp") return temp
    return 0
  }

  function label(name) {
    if (name === "cpu") return "CPU " + Math.round(cpu * 100) + "%"
    if (name === "memory") return "Memory " + memoryUsedGiB.toFixed(1) + " / " + memoryTotalGiB.toFixed(1) + " GiB"
    if (name === "temp") return tempC > 0 ? "CPU " + Math.round(tempC) + " °C" : "Temperature unavailable"
    return ""
  }

  function applyStat(text) {
    var line = String(text || "").split("\n")[0]
    var parts = line.trim().split(/\s+/).slice(1).map(Number)
    if (parts.length < 4) return
    var idle = parts[3] + (parts[4] || 0)
    var total = 0
    for (var i = 0; i < parts.length && i < 8; i++) total += parts[i]
    if (_previous) {
      var dt = total - _previous.total
      var di = idle - _previous.idle
      if (dt > 0) cpu = Math.max(0, Math.min(1, 1 - di / dt))
    }
    _previous = { total: total, idle: idle }
  }

  function applyMeminfo(text) {
    var total = 0, available = 0
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var m = lines[i].match(/^(MemTotal|MemAvailable):\s+(\d+)/)
      if (!m) continue
      if (m[1] === "MemTotal") total = Number(m[2])
      else available = Number(m[2])
    }
    if (total <= 0) return
    memory = Math.max(0, Math.min(1, 1 - available / total))
    memoryTotalGiB = total / 1048576
    memoryUsedGiB = (total - available) / 1048576
  }

  function sample() {
    statFile.reload()
    memFile.reload()
    if (tempPath !== "") tempFile.reload()
  }

  onActiveChanged: {
    _previous = null
    if (active) {
      if (tempPath === "" && !zoneProbe.running) zoneProbe.running = true
      sample()
    }
  }

  property Timer _timer: Timer {
    interval: Math.max(500, metrics.intervalMs)
    running: metrics.active
    repeat: true
    onTriggered: metrics.sample()
  }

  property FileView _stat: FileView {
    id: statFile
    path: "/proc/stat"
    printErrors: false
    onLoaded: metrics.applyStat(text())
  }

  property FileView _mem: FileView {
    id: memFile
    path: "/proc/meminfo"
    printErrors: false
    onLoaded: metrics.applyMeminfo(text())
  }

  property FileView _temp: FileView {
    id: tempFile
    path: metrics.tempPath
    printErrors: false
    onLoaded: {
      var n = Number(String(text()).trim())
      if (isFinite(n) && n > 0) metrics.tempC = n / 1000
    }
  }

  // Finds the CPU package sensor once: Intel's x86_pkg_temp, AMD's k10temp
  // and the common ARM/ACPI fallbacks, in that order of preference.
  property Process _zoneProbe: Process {
    id: zoneProbe
    command: ["sh", "-c",
      "for h in /sys/class/hwmon/hwmon*; do n=$(cat \"$h/name\" 2>/dev/null); " +
      "case \"$n\" in coretemp|k10temp|zenpower|cpu_thermal) [ -r \"$h/temp1_input\" ] && echo \"1 $h/temp1_input\";; esac; done; " +
      "for z in /sys/class/thermal/thermal_zone*; do t=$(cat \"$z/type\" 2>/dev/null); " +
      "case \"$t\" in x86_pkg_temp) echo \"0 $z/temp\";; cpu*|soc*|acpitz) echo \"2 $z/temp\";; esac; done"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").trim().split("\n").filter(function(l) { return l !== "" })
        lines.sort()
        if (lines.length > 0) metrics.tempPath = lines[0].substr(lines[0].indexOf(" ") + 1)
      }
    }
  }
}
