import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../archipelago"

// Pulse: a CPU sparkline for the bar, with memory and temperature on hover.
//
// A standard Omarchy custom QML module, so it works on Archipelago and on the
// stock bar alike. `archipelago pulse on` places it; or add by hand:
//   { "id": "archipelago-pulse", "type": "qml",
//     "source": "~/.config/omarchy/plugins/io.github.atomosdovini.archipelago/widgets/Pulse.qml" }
// Left click opens btop; right click cycles the graph: cpu, memory, temp.
Item {
  id: pulse

  property var bar
  property string moduleName
  property var settings

  readonly property bool vertical: !!bar && bar.vertical
  readonly property int samples: 28
  property string metric: settings && settings.metric ? String(settings.metric) : "cpu"
  property var history: []

  implicitWidth: vertical ? (bar ? bar.barSize : 28) : graph.width + label.implicitWidth + 14
  implicitHeight: vertical ? graph.height + 10 : (bar ? bar.barSize : 26)

  readonly property color ink: bar ? bar.foreground : "white"
  readonly property color accent: {
    var v = history.length ? history[history.length - 1] : 0
    return v > 0.92 ? Commons.Color.urgent : (v > 0.8 ? Commons.Color.warning : Commons.Color.accent)
  }

  Metrics {
    id: metrics
    active: pulse.visible
    intervalMs: 1500
    onCpuChanged: if (pulse.metric === "cpu") pulse.push(cpu)
    onMemoryChanged: if (pulse.metric === "memory") pulse.push(memory)
    onTempChanged: if (pulse.metric === "temp") pulse.push(temp)
  }

  function push(v) {
    var next = history.slice(Math.max(0, history.length - samples + 1))
    next.push(Math.max(0, Math.min(1, v)))
    history = next
    graph.requestPaint()
  }

  onMetricChanged: { history = []; graph.requestPaint() }

  Canvas {
    id: graph
    width: pulse.vertical ? 20 : 44
    height: 14
    x: pulse.vertical ? Math.round((pulse.width - width) / 2) : 6
    y: pulse.vertical ? 5 : Math.round((pulse.height - height) / 2)
    renderStrategy: Canvas.Cooperative

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      var h = pulse.history
      if (h.length < 2) return
      var n = pulse.samples - 1
      var step = width / n
      var x0 = width - (h.length - 1) * step
      function yy(v) { return height - 1 - v * (height - 2) }

      // Smooth curve through the samples (midpoint quadratic smoothing).
      ctx.beginPath()
      ctx.moveTo(x0, yy(h[0]))
      for (var i = 1; i < h.length; i++) {
        var px = x0 + (i - 1) * step, py = yy(h[i - 1])
        var cx = x0 + i * step, cy = yy(h[i])
        ctx.quadraticCurveTo(px, py, (px + cx) / 2, (py + cy) / 2)
      }
      ctx.lineTo(width, yy(h[h.length - 1]))

      // Fill under the line, fading to nothing at the baseline.
      var a = pulse.accent
      ctx.save()
      ctx.lineTo(width, height)
      ctx.lineTo(x0, height)
      ctx.closePath()
      var g = ctx.createLinearGradient(0, 0, 0, height)
      g.addColorStop(0, Qt.rgba(a.r, a.g, a.b, 0.38))
      g.addColorStop(1, Qt.rgba(a.r, a.g, a.b, 0.0))
      ctx.fillStyle = g
      ctx.fill()
      ctx.restore()

      // The line itself, redrawn on top.
      ctx.beginPath()
      ctx.moveTo(x0, yy(h[0]))
      for (var j = 1; j < h.length; j++) {
        var qx = x0 + (j - 1) * step, qy = yy(h[j - 1])
        var dx = x0 + j * step, dy = yy(h[j])
        ctx.quadraticCurveTo(qx, qy, (qx + dx) / 2, (qy + dy) / 2)
      }
      ctx.lineTo(width, yy(h[h.length - 1]))
      ctx.lineWidth = 1.4
      ctx.lineJoin = "round"
      ctx.lineCap = "round"
      ctx.strokeStyle = Qt.rgba(a.r, a.g, a.b, 0.95)
      ctx.stroke()

      // The newest sample, as a dot.
      ctx.beginPath()
      ctx.arc(width - 1.5, yy(h[h.length - 1]), 1.6, 0, Math.PI * 2)
      ctx.fillStyle = Qt.rgba(a.r, a.g, a.b, 1)
      ctx.fill()
    }
  }

  Text {
    id: label
    visible: !pulse.vertical
    anchors.left: graph.right
    anchors.leftMargin: 5
    anchors.verticalCenter: parent.verticalCenter
    color: pulse.ink
    opacity: 0.85
    font.family: pulse.bar ? pulse.bar.fontFamily : Style.font.family
    font.pixelSize: Style.font.caption
    font.features: { "tnum": 1 }
    text: {
      if (pulse.metric === "memory") return Math.round(metrics.memory * 100) + "%"
      if (pulse.metric === "temp") return metrics.tempC > 0 ? Math.round(metrics.tempC) + "°" : "–"
      return Math.round(metrics.cpu * 100) + "%"
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onEntered: if (pulse.bar) pulse.bar.showTooltip(pulse, pulse.tooltip())
    onExited: if (pulse.bar) pulse.bar.hideTooltip(pulse)
    onClicked: function(mouse) {
      if (mouse.button === Qt.RightButton) {
        var order = ["cpu", "memory", "temp"]
        pulse.metric = order[(order.indexOf(pulse.metric) + 1) % order.length]
        if (pulse.bar) pulse.bar.showTooltip(pulse, pulse.tooltip())
      } else if (pulse.bar) {
        pulse.bar.run("omarchy-launch-or-focus-tui btop")
      }
    }
  }

  function tooltip() {
    return metrics.label("cpu") + "\n" + metrics.label("memory") + "\n" + metrics.label("temp")
      + "\n\nGraph: " + metric + " · right click to change"
  }
}
