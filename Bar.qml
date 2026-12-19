import QtQuick
import Quickshell
import qs.Commons
import "file:///usr/share/omarchy/shell/plugins/bar" as Stock
import "file:///usr/share/omarchy/shell/plugins/bar/BarModel.js" as StockModel
import "archipelago"
import "archipelago/Presets.js" as Presets

// Archipelago: floating islands for the Omarchy bar.
//
// Archipelago is the stock Omarchy bar, extended rather than forked. It inherits
// every widget, panel, gesture, drag-to-reorder, notch handling and future
// fix from the bar Omarchy ships, and adds one thing: a layer of islands
// drawn under each screen's widgets, laid out from where the stock bar put
// them. If Omarchy ever changes the bar so much that Archipelago cannot find its
// widgets, the islands simply don't appear and the bar keeps working.
//
// The look lives in shell.json under `bar.archipelago` (see README), set with the
// `archipelago` command or by hand.
Stock.Bar {
  id: archipelago

  readonly property var archipelagoConfig: (barConfig && barConfig.archipelago && typeof barConfig.archipelago === "object") ? barConfig.archipelago : ({})
  readonly property var look: Presets.resolve(archipelagoConfig)
  readonly property bool islandsOn: look.layout !== "off"

  // Room around the islands. The bar strip grows by `gap` on both sides of
  // the stock thickness; the widgets stay at the stock size, centered, and
  // every exclusive zone, popup and toast clears the new thickness because
  // it reads it from here.
  readonly property int archipelagoGap: islandsOn ? look.gap : 0

  function thicknessFor(screen) {
    var base = archipelago.barSize + 2 * archipelago.archipelagoGap
    if (archipelago.vertical || !screen) return base
    return Math.max(base, StockModel.notchFloor(archipelago.displayCutouts, archipelago.position, screen.name,
      screen.width, screen.height, screen.devicePixelRatio, archipelago.panelModeFor(screen), Style.bar.notchHeight))
  }

  // Tide readings, sampled only while an island shows one.
  readonly property bool tidesShown: islandsOn && look.layout !== "beads"
    && (look.tide.left !== "none" || look.tide.center !== "none" || look.tide.right !== "none")
  property Metrics metrics: Metrics {
    active: archipelago.tidesShown && !archipelago.barHidden && !archipelago.sessionLocked
  }

  // ---------------------------------------------------------- island layers
  // One IslandLayer per bar strip (one per screen), created under the
  // strip's widgets the first time one of its slots shows up.
  property var archipelagoLayers: []

  Component {
    id: layerComponent
    IslandLayer {}
  }

  // The strip is the bar surface's direct child holding every widget; the
  // first Rectangle in it is the stock background, which the islands take
  // over from while a look is on.
  function stripFor(slot) {
    var root = slot.window ? slot.window.contentItem : null
    var it = slot
    while (it && it.parent && it.parent !== root) it = it.parent
    return it && it.parent === root ? it : null
  }

  function stockBackgroundOf(strip) {
    var kids = strip ? strip.children : []
    for (var i = 0; i < kids.length; i++) {
      var k = kids[i]
      if (k && k.color !== undefined && k.radius !== undefined && k.border !== undefined) return k
    }
    return null
  }

  function syncLayers() {
    var alive = []
    for (var a = 0; a < archipelagoLayers.length; a++) {
      var entry = archipelagoLayers[a]
      try {
        if (entry.layer && entry.layer.strip === entry.strip && entry.strip.parent) alive.push(entry)
      } catch (e) {}
    }

    var slots = moduleSlots || []
    for (var i = 0; i < slots.length; i++) {
      var slot = slots[i]
      if (!slot || !slot.window) continue
      var known = false
      for (var j = 0; j < alive.length; j++) if (alive[j].window === slot.window) { known = true; break }
      if (known) continue
      var strip = stripFor(slot)
      if (!strip) continue
      var layer = layerComponent.createObject(strip, { archipelago: archipelago, window: slot.window, strip: strip })
      if (!layer) continue
      var bg = stockBackgroundOf(strip)
      if (bg) bg.opacity = Qt.binding(function() { return archipelago.islandsOn ? 0 : 1 })
      alive.push({ window: slot.window, strip: strip, layer: layer })
      console.log("archipelago: islands on " + (slot.window.screen ? slot.window.screen.name : "?"))
    }
    archipelagoLayers = alive
  }

  onModuleSlotsChanged: Qt.callLater(syncLayers)
  Component.onCompleted: console.log("archipelago: " + look.name + " look, extending the stock bar")
}
