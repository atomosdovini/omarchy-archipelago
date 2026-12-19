import QtQuick
import qs.Commons
import qs.Commons as Commons

// The islands of one bar surface. Archipelago puts one of these under the widgets
// of each screen's bar strip. It reads where the stock bar actually laid its
// widgets out (the bar's module slots) and draws the look's islands around
// them, so whatever the bar does (drag to reorder, a widget appearing, the
// tray's drawer opening, a notch moving the center) the islands follow.
Item {
  id: shore

  // Set by Archipelago at creation.
  property var archipelago: null
  property var window: null
  property var strip: null

  anchors.fill: parent
  z: -1

  readonly property var look: archipelago ? archipelago.look : null
  readonly property bool on: !!look && look.layout !== "off"
  visible: on

  ListModel { id: islands }

  // Material from the stock background cycle (double-click the bar):
  // opaque, glassy (Hyprland blurs what shows through) or clear.
  readonly property string material: !archipelago ? "opaque" : (archipelago.transparent ? "clear" : (archipelago.glassy ? "glassy" : "opaque"))
  readonly property real fillAlpha: !look ? 0 : (material === "clear" ? look.clear : (material === "glassy" ? look.glassy : look.opaque))
  readonly property real borderAlpha: !look ? 0 : (material === "clear" ? Math.max(look.border, look.clearBorder) : look.border)
  readonly property color surfaceColor: {
    var c = Commons.Color.bar.background
    return Qt.rgba(c.r, c.g, c.b, fillAlpha)
  }

  function radiusFor(thickness) {
    if (!look) return 0
    if (look.radius === "pill") return thickness / 2
    if (look.radius === "theme") return Math.min(thickness / 2, Style.cornerRadius)
    return Math.min(thickness / 2, look.radius)
  }

  function groupOf(region) {
    if (region === "left") return "left"
    if (region === "right") return "right"
    if (region === "center" || region === "centerBegin" || region === "centerEnd") return "center"
    return ""
  }

  function tideFor(group) {
    if (!look || !look.tide) return "none"
    return look.tide[group] || "none"
  }

  // ---------------------------------------------------------------- hooks
  // Geometry is event driven: every slot, and every item between it and
  // the strip, reports moves and resizes, and one recompute runs per turn
  // of the event loop however many of them fire.
  property var hooked: []

  function schedule() { if (shore) Qt.callLater(shore.recompute) }

  function hook(obj) {
    if (!obj || hooked.indexOf(obj) !== -1) return
    hooked.push(obj)
    var sigs = ["xChanged", "yChanged", "widthChanged", "heightChanged", "visibleChanged", "hoveredChanged"]
    for (var i = 0; i < sigs.length; i++)
      if (obj[sigs[i]] && typeof obj[sigs[i]].connect === "function") obj[sigs[i]].connect(shore.schedule)
  }

  // Hooks outlive nothing: a layer going away (the plugin removed, a
  // screen unplugged) drops every connection it made.
  Component.onDestruction: {
    var sigs = ["xChanged", "yChanged", "widthChanged", "heightChanged", "visibleChanged", "hoveredChanged"]
    for (var h = 0; h < hooked.length; h++) {
      var obj = hooked[h]
      if (!obj) continue
      for (var i = 0; i < sigs.length; i++) {
        try { if (obj[sigs[i]]) obj[sigs[i]].disconnect(shore.schedule) } catch (e) {}
      }
    }
    hooked = []
  }

  function hookChain(slot) {
    var it = slot
    while (it && it !== strip) {
      hook(it)
      it = it.parent
    }
  }

  // The stock bar keeps its side sections a fixed distance from the screen
  // edge; Archipelago moves them in so each island keeps `gap` of clearance on
  // every side, the same as above and below it.
  function placeSideList(list, region) {
    if (!list || !list.anchors) return
    var m = Style.space(8)
    if (on) {
      if (look.layout === "capsule") m = look.inset + look.pad
      else if (look.layout === "beads") m = look.gap + 3
      else m = look.gap + look.pad
    }
    var vertical = archipelago.vertical
    if (region === "left") {
      if (vertical) { if (list.anchors.topMargin !== m) list.anchors.topMargin = m }
      else if (list.anchors.leftMargin !== m) list.anchors.leftMargin = m
    } else {
      if (vertical) { if (list.anchors.bottomMargin !== m) list.anchors.bottomMargin = m }
      else if (list.anchors.rightMargin !== m) list.anchors.rightMargin = m
    }
  }

  // ------------------------------------------------------------- recompute
  function recompute() {
    if (!archipelago || !strip || !window) return
    var slots = archipelago.moduleSlots || []
    var vertical = archipelago.vertical
    var stripW = strip.width, stripH = strip.height
    var cross = archipelago.barSize
    var thickness = vertical ? stripW : stripH
    var crossStart = Math.round((thickness - cross) / 2)

    var groups = { left: null, center: null, right: null }
    var beads = []
    var sideListsDone = {}

    for (var i = 0; i < slots.length; i++) {
      var slot = slots[i]
      if (!slot || slot.window !== window) continue
      var group = groupOf(slot.region)
      if (!group) continue
      hookChain(slot)
      if ((group === "left" || group === "right") && slot.parent && !sideListsDone[group]) {
        placeSideList(slot.parent, group)
        sideListsDone[group] = true
      }
      if (!slot.visible || slot.width < 1 || slot.height < 1) continue
      var p = slot.mapToItem(strip, 0, 0)
      var a0 = vertical ? p.y : p.x
      var len = vertical ? slot.height : slot.width
      var lit = !!archipelago.activePopout && slot.activeItem === archipelago.activePopout
      var hovered = slot.hovered === true

      var g = groups[group]
      if (!g) g = groups[group] = { start: a0, end: a0 + len, lit: false, hovered: false, order: i }
      g.start = Math.min(g.start, a0)
      g.end = Math.max(g.end, a0 + len)
      g.lit = g.lit || lit
      g.hovered = g.hovered || hovered

      beads.push({ key: "bead:" + slot.widgetKey, start: a0, end: a0 + len, lit: lit, hovered: hovered, group: group })
    }

    var specs = []
    function push(key, start, end, crossA, crossLen, fused, tide, lit, hovered) {
      var spec = {
        key: key,
        sx: vertical ? crossA : start,
        sy: vertical ? start : crossA,
        sw: vertical ? crossLen : end - start,
        sh: vertical ? end - start : crossLen,
        fusedEdge: fused, tideMetric: tide, litOn: lit, hoverOn: hovered,
        radius: radiusFor(Math.min(crossLen, end - start, cross))
      }
      specs.push(spec)
    }

    if (on) {
      var layout = look.layout
      if (layout === "capsule") {
        if (groups.left || groups.center || groups.right) {
          var stripLen = vertical ? stripH : stripW
          var anyLit = (groups.left && groups.left.lit) || (groups.center && groups.center.lit) || (groups.right && groups.right.lit)
          push("capsule", look.inset, stripLen - look.inset, crossStart, cross, "", tideFor("right"), false, false)
          if (anyLit) specs[specs.length - 1].litOn = true
        }
      } else if (layout === "beads") {
        // A bead reaches out into the free space beside it, up to 4px, and
        // stops 1.5px short of its neighbour, so two touching widgets read
        // as two beads rather than one smear.
        beads.sort(function(x, y) { return x.start - y.start })
        for (var b = 0; b < beads.length; b++) {
          var bd = beads[b]
          var before = b > 0 && beads[b - 1].group === bd.group ? bd.start - beads[b - 1].end : 8
          var after = b < beads.length - 1 && beads[b + 1].group === bd.group ? beads[b + 1].start - bd.end : 8
          var grow0 = Math.min(4, before / 2) - 1.5
          var grow1 = Math.min(4, after / 2) - 1.5
          push(bd.key, bd.start - grow0, bd.end + grow1, crossStart + 1, cross - 2, "", "none", bd.lit, bd.hovered)
        }
      } else {
        var names = ["left", "center", "right"]
        for (var n = 0; n < names.length; n++) {
          var gg = groups[names[n]]
          if (!gg) continue
          var s = gg.start - look.pad
          var e = gg.end + look.pad
          if (layout === "notch" && names[n] === "center") {
            var edge = archipelago.position
            var fusedCross = crossStart + cross
            if (edge === "top" || edge === "left") push("center", s, e, 0, fusedCross, edge, tideFor("center"), gg.lit, gg.hovered)
            else push("center", s, e, crossStart, thickness - crossStart, edge, tideFor("center"), gg.lit, gg.hovered)
          } else {
            push(names[n], s, e, crossStart, cross, "", tideFor(names[n]), gg.lit, gg.hovered)
          }
        }
      }
    }

    // Update the model in place, matched by key, so islands that stay glide
    // to their new geometry instead of being rebuilt.
    for (var k = 0; k < specs.length; k++) {
      var at = -1
      for (var j = k; j < islands.count; j++) {
        if (islands.get(j).key === specs[k].key) { at = j; break }
      }
      if (at === -1) islands.insert(k, specs[k])
      else {
        if (at !== k) islands.move(at, k, 1)
        islands.set(k, specs[k])
      }
    }
    while (islands.count > specs.length) islands.remove(islands.count - 1)
  }

  Connections {
    target: shore.archipelago
    function onModuleSlotsChanged() {
      // Slots are rebuilt when widgets move; forget the ones that are gone.
      shore.hooked = shore.hooked.filter(function(o) { return o !== null && o !== undefined })
      shore.schedule()
    }
    function onActivePopoutChanged() { shore.schedule() }
    function onPositionChanged() { shore.schedule() }
    function onLookChanged() { shore.schedule() }
    function onBarSizeChanged() { shore.schedule() }
  }
  Connections {
    target: shore.strip
    function onWidthChanged() { shore.schedule() }
    function onHeightChanged() { shore.schedule() }
  }
  onOnChanged: schedule()
  Component.onCompleted: schedule()

  // Belt and braces: a slow pass picks up anything no signal reported.
  Timer {
    interval: 1500
    running: shore.visible
    repeat: true
    onTriggered: shore.recompute()
  }

  Repeater {
    model: islands

    Island {
      required property int index
      required property string key
      required property real sx
      required property real sy
      required property real sw
      required property real sh
      required property real radius
      required property string fusedEdge
      required property string tideMetric
      required property bool litOn
      required property bool hoverOn

      tx: sx
      ty: sy
      tw: sw
      th: sh
      radiusPx: radius
      fused: fusedEdge
      lit: litOn
      hovered: hoverOn
      introIndex: index
      motion: !!shore.look && shore.look.motion
      fill: shore.surfaceColor
      foreground: shore.archipelago ? shore.archipelago.barForeground : "white"
      accent: Commons.Color.accent
      borderAlpha: shore.borderAlpha
      sheen: shore.look ? shore.look.sheen : 0
      tideOn: tideMetric !== "none" && !!shore.archipelago
      tideLevel: tideOn ? shore.archipelago.metrics.level(tideMetric) : 0
      tideColor: tideLevel > 0.92 ? Commons.Color.urgent : (tideLevel > 0.8 ? Commons.Color.warning : Commons.Color.accent)
    }
  }
}
