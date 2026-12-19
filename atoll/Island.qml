import QtQuick
import qs.Commons

// One island: a rounded, softly lit surface behind a group of widgets.
// Geometry glides when the widgets on it change, its hairline brightens
// under the pointer and takes the accent while one of its panels is open,
// and its tide rises with the reading it is given.
Item {
  id: island

  // Target geometry in the bar strip's coordinates.
  property real tx: 0
  property real ty: 0
  property real tw: 0
  property real th: 0

  property real radiusPx: 0
  property color fill: "transparent"
  property color foreground: "white"
  property color accent: "white"
  property real borderAlpha: 0.1
  property real sheen: 0.05
  property bool hovered: false
  property bool lit: false
  property bool motion: true
  property int introIndex: 0

  // "" floats; "top" / "bottom" / "left" / "right" fuses that side to the
  // screen edge, with inverse fillets where it meets it (the notch look).
  property string fused: ""

  property bool tideOn: false
  property real tideLevel: 0
  property color tideColor: accent
  Behavior on tideColor { ColorAnimation { duration: Style.duration(600) } }

  readonly property int glide: motion ? Style.duration(340) : 0

  // Geometry follows without animating until the island has been placed
  // once, so a new island appears where it belongs instead of flying in
  // from the corner.
  property bool placed: false
  x: tx
  y: ty
  width: Math.max(0, tw)
  height: Math.max(0, th)
  Behavior on x { enabled: island.placed; NumberAnimation { duration: island.glide; easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
  Behavior on y { enabled: island.placed; NumberAnimation { duration: island.glide; easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
  Behavior on width { enabled: island.placed; NumberAnimation { duration: island.glide; easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
  Behavior on height { enabled: island.placed; NumberAnimation { duration: island.glide; easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

  // Arrival: each island rises into place a beat after the one before.
  opacity: 0
  scale: 0.9
  transformOrigin: Item.Center
  Component.onCompleted: {
    Qt.callLater(function() { island.placed = true })
    introDelay.interval = island.motion ? 60 + introIndex * 70 : 0
    introDelay.start()
  }
  Timer {
    id: introDelay
    onTriggered: { island.opacity = 1; island.scale = 1 }
  }
  Behavior on opacity { NumberAnimation { duration: island.motion ? Style.duration(420) : 0; easing.type: Easing.OutCubic } }
  Behavior on scale { NumberAnimation { duration: island.motion ? Style.duration(520) : 0; easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

  function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
  function mix(a, b, t) {
    return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t)
  }

  readonly property real r: Math.min(radiusPx, Math.min(width, height) / 2)
  property color edgeColor: lit ? withAlpha(accent, 0.75)
    : withAlpha(foreground, Math.min(1, borderAlpha * (hovered ? 1.9 : 1)))
  Behavior on edgeColor { ColorAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

  // The surface, lit from above: its top edge picks up a little of the text
  // color, fading out by the middle.
  Rectangle {
    id: surface
    anchors.fill: parent
    radius: island.r
    antialiasing: true
    gradient: Gradient {
      orientation: Gradient.Vertical
      GradientStop { position: 0.0; color: island.fill.a > 0 ? island.mix(island.fill, island.withAlpha(island.foreground, Math.max(island.fill.a, 0.0001)), island.sheen) : "transparent" }
      GradientStop { position: 0.55; color: island.fill }
      GradientStop { position: 1.0; color: island.fill }
    }
  }

  // Squares off the fused side.
  Rectangle {
    visible: island.fused !== "" && island.fill.a > 0
    color: island.fill
    x: island.fused === "right" ? parent.width - width : 0
    y: island.fused === "bottom" ? parent.height - height : 0
    width: (island.fused === "left" || island.fused === "right") ? island.r : parent.width
    height: (island.fused === "top" || island.fused === "bottom") ? island.r : parent.height
  }

  // The inverse fillets where a fused island meets the edge.
  Repeater {
    model: island.fused !== "" && island.fill.a > 0 ? 2 : 0
    Canvas {
      required property int index
      readonly property int ear: Math.max(4, Math.round(island.r * 0.7))
      readonly property bool horizontalEdge: island.fused === "top" || island.fused === "bottom"
      width: ear
      height: ear
      x: horizontalEdge ? (index === 0 ? -ear : island.width) : (island.fused === "left" ? 0 : island.width - ear)
      y: horizontalEdge ? (island.fused === "top" ? 0 : island.height - ear) : (index === 0 ? -ear : island.height)
      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.fillStyle = island.fill
        ctx.fillRect(0, 0, width, height)
        ctx.globalCompositeOperation = "destination-out"
        ctx.beginPath()
        // Center of the circle that is cut away, on the corner away from
        // the island and the edge.
        var cx = horizontalEdge ? (index === 0 ? 0 : width) : (island.fused === "left" ? width : 0)
        var cy = horizontalEdge ? (island.fused === "top" ? height : 0) : (index === 0 ? 0 : height)
        ctx.arc(cx, cy, width, 0, Math.PI * 2)
        ctx.fill()
      }
      Connections {
        target: island
        function onFillChanged() { requestPaint() }
      }
      onWidthChanged: requestPaint()
    }
  }

  // The tide: the island's own shape, filled from the bottom to the level
  // of its reading, with a brighter waterline.
  Rectangle {
    id: tide
    anchors.fill: parent
    radius: island.r
    antialiasing: true
    visible: island.tideOn && presence > 0.001
    property real level: island.tideOn ? Math.max(0, Math.min(1, island.tideLevel)) : 0
    Behavior on level { NumberAnimation { duration: island.motion ? Style.duration(900) : 0; easing.type: Easing.InOutSine } }
    readonly property real surfaceAt: 1 - level
    // A near-empty tide would leave its waterline lying along the bottom
    // edge like an underline; it fades in over the first few percent.
    readonly property real presence: Math.min(1, Math.max(0, (level - 0.03) / 0.12))
    color: "transparent"
    gradient: Gradient {
      orientation: Gradient.Vertical
      GradientStop { position: 0.0; color: "transparent" }
      GradientStop { position: Math.max(0.0, tide.surfaceAt - 0.002); color: "transparent" }
      GradientStop { position: tide.surfaceAt; color: island.withAlpha(island.tideColor, 0.42 * tide.presence) }
      GradientStop { position: Math.min(1.0, tide.surfaceAt + 0.07); color: island.withAlpha(island.tideColor, 0.16 * tide.presence) }
      GradientStop { position: 1.0; color: island.withAlpha(island.tideColor, 0.26 * tide.presence) }
    }
  }

  // The hairline.
  Rectangle {
    anchors.fill: parent
    visible: island.fused === "" && island.edgeColor.a > 0.001
    radius: island.r
    antialiasing: true
    color: "transparent"
    border.width: 1
    border.color: island.edgeColor
  }
}
