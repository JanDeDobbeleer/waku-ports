function field(value, key) { return value === undefined || value === null ? undefined : value[key] }
function refreshHistory(backend) {
  if (backend && typeof backend.refreshHistory === "function") backend.refreshHistory()
}
function historyDuration(seconds, fmt) {
  var total = Math.max(0, Math.floor(Number(seconds || 0) / 60))
  var format = typeof fmt === "function" ? fmt : String
  return format(Math.floor(total / 60)) + "h " + format(total % 60) + "m"
}
function sequenceLength(value) {
  var length = value === undefined || value === null ? 0 : Number(value.length)
  return isFinite(length) && length > 0 ? Math.floor(length) : 0
}
function sequenceItem(value, index) { return value === undefined || value === null ? undefined : value[index] }
function setContentOpacity(content, key, opacity) {
  var target = content === undefined || content === null ? null : content[key]
  if (target) target.opacity = opacity
}

function clampIndex(index, length) {
  if (length <= 0) return 0
  return Math.max(0, Math.min(length - 1, index))
}

function selectProfileIndex(index, delta, profiles) {
  var values = Array.isArray(profiles) ? profiles : []
  if (values.length === 0) return 0
  return clampIndex(index + delta, values.length)
}

// The battery figures the panel shows, from UPower's display device: plain
// digits with the unit attached ("13.1W", "1h 25m"), like the Linux helper
// printed them. Windows reports no charge cycles or charge limit.
function batteryReadings(device) {
  var d = device || {}
  if (!d.isPresent) return {}
  var readings = { percentage: Math.round(batteryFraction(d) * 100) + "%" }
  if (d.energyCapacity > 0) readings.size = Number(d.energyCapacity).toFixed(1) + "Wh"
  if (d.healthSupported && isFinite(Number(d.healthPercentage))) readings.health = Math.round(Number(d.healthPercentage)) + "%"
  if (d.changeRate !== 0) readings.rate = Math.abs(Number(d.changeRate)).toFixed(1) + "W"
  var seconds = Number(d.timeToEmpty) > 0 ? Number(d.timeToEmpty) : Number(d.timeToFull)
  if (seconds > 0) {
    var minutes = Math.round(seconds / 60)
    readings.time = Math.floor(minutes / 60) + "h " + (minutes % 60) + "m"
  }
  return readings
}

// The profile names the panel lists for the power modes Windows offers.
function profileNames(hasPerformance) {
  return hasPerformance ? ["power-saver", "balanced", "performance"] : ["power-saver", "balanced"]
}

function profileName(profile, values) {
  if (profile === values.PowerSaver) return "power-saver"
  if (profile === values.Performance) return "performance"
  return "balanced"
}

function profileValue(name, values) {
  if (name === "power-saver") return values.PowerSaver
  if (name === "performance") return values.Performance
  return values.Balanced
}

function profileIcon(name) {
  if (name === "power-saver") return "󰌪"
  if (name === "balanced") return "󰊚"
  if (name === "performance") return "󰓅"
  return "󰂄"
}

function batteryFraction(device) {
  return device && device.isPresent ? Math.max(0, Math.min(1, device.percentage)) : 0
}

function chargeThresholdActive(device, onBattery, states) {
  var d = device || {}
  var s = states || {}
  if (!(d && d.isPresent && !onBattery)) return false

  var fraction = batteryFraction(d)
  if (d.state === s.Discharging) return false
  if (d.state === s.PendingCharge) return true
  if (d.state === s.FullyCharged && fraction < 0.99) return true
  if (d.state !== s.Charging || fraction >= 0.99) return false

  return Number(d.changeRate || 0) <= 0.2 || Number(d.timeToFull || 0) >= 8 * 60 * 60
}

function batteryIcon(device, onBattery, states) {
  var d = device || {}
  if (!d.isPresent) return ""

  // Line-style glyphs: the filled Material set outweighs the bar text.
  var chargingIcons = ["󱊤", "󱊥", "󱊦"]
  var defaultIcons = ["󰂎", "󱊡", "󱊢", "󱊣"]
  var level = Math.max(0, Math.min(1, d.percentage))
  var index = level < 0.1 ? 0 : level < 0.35 ? 1 : level < 0.7 ? 2 : 3
  var chargingIndex = Math.max(0, index - 1)
  var threshold = chargeThresholdActive(d, onBattery, states)

  if (threshold) return defaultIcons[index]
  if (d.state === states.FullyCharged) return "󱊦"
  if (!onBattery) return chargingIcons[chargingIndex]
  return defaultIcons[index]
}

function modeLabel(device, onBattery, states, tr) {
  var t = typeof tr === "function" ? tr : function(key, english) { return english }
  var d = device || {}
  if (!d.isPresent) return ""

  var percentage = d.isPresent ? d.percentage : 0
  if (chargeThresholdActive(d, onBattery, states)) return t("power.threshold", "Threshold")
  if (onBattery) return t("power.onBattery", "On battery")
  if (!onBattery && percentage >= 1) return t("power.fullyCharged", "Fully charged")
  return t("power.charging", "Charging")
}

// The battery figures (from UPower's display device on Windows) answer in plain
// digits with the unit attached ("13.1W", "1h 25m"); the panel writes each number in the
// language's digits and decimal separator, keeping its decimals and unit.
function localizeReading(raw, fmt) {
  var f = typeof fmt === "function" ? fmt : function(v, d) { return d === undefined ? String(v) : Number(v).toFixed(d) }
  return String(raw === undefined || raw === null ? "" : raw).replace(/\d+(?:\.\d+)?/g, function(number) {
    var dot = number.indexOf(".")
    return f(Number(number), dot < 0 ? undefined : number.length - dot - 1)
  })
}

function profileLabel(name, tr) {
  var t = typeof tr === "function" ? tr : function(key, english) { return english }
  var value = String(name || "")
  if (value === "power-saver") return t("power.modeBestEfficiency", "Best power efficiency")
  if (value === "balanced") return t("power.profileBalanced", "Balanced")
  if (value === "performance") return t("power.modeBestPerformance", "Best performance")
  return value.charAt(0).toUpperCase() + value.slice(1)
}

if (typeof module !== "undefined") {
  module.exports = {
    field: field,
    refreshHistory: refreshHistory,
    historyDuration: historyDuration,
    sequenceLength: sequenceLength,
    sequenceItem: sequenceItem,
    setContentOpacity: setContentOpacity,
    clampIndex: clampIndex,
    selectProfileIndex: selectProfileIndex,
    batteryReadings: batteryReadings,
    profileNames: profileNames,
    profileName: profileName,
    profileValue: profileValue,
    profileIcon: profileIcon,
    batteryFraction: batteryFraction,
    chargeThresholdActive: chargeThresholdActive,
    batteryIcon: batteryIcon,
    modeLabel: modeLabel,
    profileLabel: profileLabel,
    localizeReading: localizeReading
  }
}
