.pragma library

// Archipelago looks. A preset is a complete, tuned look; everything in
// `bar.archipelago` of shell.json overrides one key of it.
//
//   layout   islands | capsule | beads | notch | off
//   gap      space between the islands and the screen edge (px)
//   pad      room an island leaves around its widgets along the bar (px)
//   inset    capsule only: distance from the screen's side edges (px)
//   radius   "pill" | "theme" (Hyprland rounding) | a number of px
//   opaque   island fill alpha with the bar background set to opaque
//   glassy   island fill alpha with it set to glassy (blurred by Hyprland)
//   clear    island fill alpha with it set to none
//   border   hairline alpha, of the bar text color
//   sheen    strength of the light falling on the top edge
//   tide     metric each island fills with: { left, center, right }
//            cpu | memory | temp | none
var presets = {
  islands: {
    label: "Islands",
    blurb: "Three floating islands, one per section",
    layout: "islands", gap: 4, pad: 7, inset: 0, radius: "pill",
    opaque: 0.94, glassy: 0.58, clear: 0.0,
    border: 0.10, clearBorder: 0.22, sheen: 0.06,
    tide: { left: "none", center: "none", right: "cpu" }
  },
  capsule: {
    label: "Capsule",
    blurb: "One floating capsule, clear of every edge",
    layout: "capsule", gap: 4, pad: 10, inset: 6, radius: "pill",
    opaque: 0.94, glassy: 0.58, clear: 0.0,
    border: 0.10, clearBorder: 0.22, sheen: 0.05,
    tide: { left: "none", center: "none", right: "cpu" }
  },
  beads: {
    label: "Beads",
    blurb: "Every widget its own pill",
    layout: "beads", gap: 4, pad: 0, inset: 0, radius: "pill",
    opaque: 0.94, glassy: 0.6, clear: 0.0,
    border: 0.12, clearBorder: 0.24, sheen: 0.07,
    tide: { left: "none", center: "none", right: "none" }
  },
  notch: {
    label: "Notch",
    blurb: "The center hangs from the edge; the sides float",
    layout: "notch", gap: 4, pad: 12, inset: 0, radius: "pill",
    opaque: 0.96, glassy: 0.62, clear: 0.0,
    border: 0.08, clearBorder: 0.2, sheen: 0.0,
    tide: { left: "none", center: "none", right: "cpu" }
  },
  hairline: {
    label: "Hairline",
    blurb: "Outlines only, nothing filled",
    layout: "islands", gap: 4, pad: 7, inset: 0, radius: "theme",
    opaque: 0.0, glassy: 0.0, clear: 0.0,
    border: 0.26, clearBorder: 0.3, sheen: 0.0,
    tide: { left: "none", center: "none", right: "cpu" }
  },
  off: {
    label: "Off",
    blurb: "The stock Omarchy bar, untouched",
    layout: "off", gap: 0, pad: 0, inset: 0, radius: 0,
    opaque: 0, glassy: 0, clear: 0, border: 0, clearBorder: 0, sheen: 0,
    tide: { left: "none", center: "none", right: "none" }
  }
}

var order = ["islands", "capsule", "beads", "notch", "hairline", "off"]
var metrics = ["cpu", "memory", "temp", "none"]

function clamp(v, lo, hi, fallback) {
  var n = Number(v)
  if (!isFinite(n)) return fallback
  return Math.max(lo, Math.min(hi, n))
}

function metric(v, fallback) {
  var s = String(v === undefined || v === null ? "" : v).toLowerCase()
  if (s === "off" || s === "false") return "none"
  return metrics.indexOf(s) !== -1 ? s : fallback
}

// Everything a renderer needs, filled in and range-checked, so a typo in
// shell.json degrades to the preset value rather than a broken bar.
function resolve(config) {
  var cfg = config && typeof config === "object" ? config : {}
  var name = String(cfg.preset || "islands").toLowerCase()
  var base = presets[name] || presets.islands
  if (!presets[name]) name = "islands"

  var look = {}
  for (var k in base) look[k] = base[k]
  look.name = name

  look.gap = Math.round(clamp(cfg.gap, 0, 16, base.gap))
  look.pad = Math.round(clamp(cfg.pad, 0, 24, base.pad))
  look.inset = Math.round(clamp(cfg.inset, 0, 400, base.inset))
  look.opaque = clamp(cfg.opaque, 0, 1, base.opaque)
  look.glassy = clamp(cfg.glassy, 0, 1, base.glassy)
  look.clear = clamp(cfg.clear, 0, 1, base.clear)
  look.border = clamp(cfg.border, 0, 1, base.border)
  look.sheen = clamp(cfg.sheen, 0, 0.3, base.sheen)

  var r = cfg.radius !== undefined ? cfg.radius : base.radius
  look.radius = (r === "pill" || r === "theme") ? r : Math.round(clamp(r, 0, 64, 0))

  var tide = { left: base.tide.left, center: base.tide.center, right: base.tide.right }
  if (typeof cfg.tide === "string") {
    tide.right = metric(cfg.tide, tide.right)
  } else if (cfg.tide && typeof cfg.tide === "object") {
    tide.left = metric(cfg.tide.left, tide.left)
    tide.center = metric(cfg.tide.center, tide.center)
    tide.right = metric(cfg.tide.right, tide.right)
  }
  look.tide = tide
  look.motion = cfg.motion !== false
  return look
}

function next(name) {
  var i = order.indexOf(String(name || ""))
  // "off" is left out of the cycle: cycling should never land on no look.
  var n = (i + 1) % (order.length - 1)
  return order[n]
}
