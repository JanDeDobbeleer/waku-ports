const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const vm = require("node:vm")

function load(file) {
  const context = vm.createContext({})
  const source = fs.readFileSync(path.join(__dirname, "..", file), "utf8").replace(".pragma library", "")
  vm.runInContext(source, context)
  return context
}

const favorites = load("plugins/menu/Favorites.js")
const bluetooth = load("plugins/panels/bluetooth/Model.js")
const buds = { name: "Travel Buds" }
assert.equal(bluetooth.bluetoothOutputId([{ id: "1", name: "Headphones (Travel Buds)" }], buds), "1")
assert.equal(bluetooth.bluetoothOutputId([{ id: "1", name: "Speakers" }], buds), "")
assert.equal(bluetooth.bluetoothOutputId([{ id: "1", name: "Travel Buds" }, { id: "2", name: "Headphones (Travel Buds)" }], buds), "")
assert.equal(bluetooth.bluetoothOutputId([{ id: "1", name: "Travel Buds Other" }], buds), "")
const wifiUtils = load("modules/qs/compat/WifiDeviceItemUtils.js")
assert.equal(wifiUtils.enterprise({ enterprise: true }), true)
assert.equal(wifiUtils.owe({ owe: true }), true)
assert.equal(wifiUtils.hidden({ hidden: true }), true)
const values = value => Array.from(value)
assert.deepEqual(values(favorites.parse('["terminal","browser","terminal","unknown"]', [])), ["terminal", "browser"])
assert.deepEqual(values(favorites.parse("[]", ["browser"])), [])
assert.deepEqual(values(favorites.parse("{", ["browser"])), ["browser"])
assert.deepEqual(values(favorites.parse("{}", ["browser"])), ["browser"])
const labels = { browser: "Browser", explorer: "File Explorer", terminal: "Windows Terminal", unavailable: "unavailable" }
const favoriteRows = favorites.rows(favorites.defaults(), false, labels)
assert.deepEqual(values(favoriteRows).map(row => row.action), ["browser", "explorer", "terminal"])
assert.equal(favoriteRows[2].disabled, true)
assert.equal(favoriteRows[2].label, "Windows Terminal (unavailable)")
assert.equal(favorites.rows(["terminal"], true, labels)[0].disabled, false)
assert.equal(favorites.duplicatesFavorite({ kind: "app", label: "Windows Terminal" }, ["terminal"], true), true)
assert.equal(favorites.duplicatesFavorite({ kind: "app", label: "Windows Terminal" }, ["terminal"], false), false)
assert.equal(favorites.duplicatesFavorite({ kind: "action", label: "File Explorer" }, ["explorer"], true), false)

const menu = load("plugins/menu/MenuModel.js")
const items = {
  apps: { id: "apps", parent: "root", kind: "menu" },
  explorer: { id: "explorer", parent: "apps", kind: "app", label: "File Explorer", order: 0 },
  other: { id: "other", parent: "apps", kind: "app", label: "Other", order: 1 }
}
const displayed = []
const launcher = {
  dmenuActive: false, rowsLoaded: true, activeMenu: "apps", filterText: "",
  items, itemOrder: ["apps", "explorer", "other"], layoutSerial: 0,
  isVisible: () => true,
  displayRow: entry => ({ itemId: entry.id, kind: entry.kind, label: entry.label, section: "" }),
  favoriteRows: () => favorites.rows(["explorer"], true, labels),
  duplicatesFavorite: row => favorites.duplicatesFavorite(row, ["explorer"], true),
  settleCursor() {}, revealCursor() {}
}
const display = { clear() { displayed.length = 0 }, append(row) { displayed.push(row) }, get count() { return displayed.length } }
menu.rebuildDisplay(launcher, display, callback => callback())
assert.deepEqual(displayed.map(row => row.itemId), ["favorite.explorer", "other"])
assert.deepEqual(displayed.map(row => row.section), ["favorites", "apps"])
launcher.favoriteRows = () => []
menu.rebuildDisplay(launcher, display, callback => callback())
assert.deepEqual(displayed.map(row => row.itemId), ["explorer", "other"])

const search = load("plugins/menu/WindowsSearch.js")
for (const [query, expected] of [
  ["2+2", "4"], ["2*(3+4)", "14"], ["-2.5*4", "-10"], [".5+0.25", "0.75"],
  ["1/0", ""], ["1+", ""], ["1+abc", ""], ["2**3", ""], ["1+2)", ""]
]) {
  assert.equal(search.calculate(query), expected, query)
}

const windows = [{ hwnd: 42, title: "Editor", appId: "code", activate() { this.activated = true } }]
assert.equal(search.results("edit", windows)[0].action, "42")
assert.equal(search.results("code", windows)[0].label, "Editor")
assert.equal(search.results("missing", windows).length, 0)
search.activateWindow(windows, "42")
assert.equal(windows[0].activated, true)
search.activateWindow([], "42")

const bar = load("plugins/bar/BarModel.js")
const warmTimer = { running: false }
const delayTimer = { starts: 0, restart() { this.starts++ } }
const callbacks = []
const target = { hovered: true }
const tooltip = {
  tooltipShown: false, tooltipRequest: 0,
  targetTooltipHovered(item) { return !!item && item.hovered },
  clearTooltip() {
    if (this.tooltipShown) warmTimer.running = true
    this.tooltipShown = false
    this.pendingTooltipTarget = null
    this.pendingTooltipText = ""
    this.tooltipTarget = null
    this.tooltipText = ""
  }
}
const showTooltip = (item, text) => bar.showTooltip(tooltip, item, text, fn => callbacks.push(fn), warmTimer, delayTimer)
showTooltip(target, "First")
callbacks.shift()()
assert.equal(delayTimer.starts, 1)
assert.equal(tooltip.tooltipText, "First")
tooltip.tooltipShown = true
showTooltip(target, "Second")
callbacks.shift()()
assert.equal(tooltip.tooltipShown, true)
assert.equal(tooltip.tooltipText, "Second")
warmTimer.running = false
tooltip.tooltipShown = false
showTooltip(target, "Stale")
showTooltip(target, "Latest")
callbacks.shift()()
assert.equal(tooltip.tooltipText, "")
callbacks.shift()()
assert.equal(tooltip.tooltipText, "Latest")
target.hovered = false
showTooltip(target, "Not hovered")
assert.equal(tooltip.tooltipTarget, null)

const workspaces = load("plugins/bar/widgets/WorkspacesModel.js")
for (const desktopCount of [0, 4, 5, 6, 9]) {
  const desktopSlots = workspaces.slots({
    workspaces: Array.from({ length: desktopCount }, (_, index) => ({
      active: index === desktopCount - 1
    }))
  }, 5)
  assert.equal(desktopSlots.length, Math.max(5, desktopCount + 1), "keep a spare slot beyond the last desktop")
  const spare = desktopSlots[desktopCount]
  assert.equal(spare.number, desktopCount + 1)
  assert.equal(spare.exists, false)
  assert.equal(workspaces.canFocus(spare), true, "the spare slot must allow desktop creation")
}
const slots = workspaces.slots({
  workspaces: [{}, {}, {}, { active: true }]
}, 5)
assert.equal(workspaces.canFocus(slots[4]), true, "clicking a placeholder must allow desktop creation")
assert.equal(workspaces.canFocus(slots[0]), true, "existing inactive desktops remain clickable")
assert.equal(workspaces.canFocus(slots[3]), false, "clicking the active desktop remains a no-op")
const focusedWorkspaces = []
const workspaceRoot = {
  slots, wheelAccumulator: 0,
  focusWorkspace(number) { focusedWorkspaces.push(number) }
}
workspaces.scroll(workspaceRoot, -120, { steps: -1, remainder: 0 })
assert.deepEqual(focusedWorkspaces, [], "scrolling must not create a desktop")
workspaces.scroll(workspaceRoot, 120, { steps: 1, remainder: 0 })
assert.deepEqual(focusedWorkspaces, [3], "scrolling still focuses an existing desktop")

const workspaceActions = []
const clickRoot = {
  canRemoveWorkspace: true,
  focusWorkspace(number) { workspaceActions.push(["focus", number]) },
  removeWorkspace(number) { workspaceActions.push(["remove", number]) }
}
workspaces.press(clickRoot, slots[1], 2, 1, 2)
workspaces.press(clickRoot, slots[3], 2, 1, 2)
assert.deepEqual(workspaceActions, [["remove", 2], ["remove", 4]], "right-click removes the chosen inactive or active desktop")
workspaces.press(clickRoot, slots[4], 2, 1, 2)
clickRoot.canRemoveWorkspace = false
workspaces.press(clickRoot, slots[1], 2, 1, 2)
workspaces.press(clickRoot, slots[1], 4, 1, 2)
workspaces.press(clickRoot, slots[3], 1, 1, 2)
assert.equal(workspaceActions.length, 2, "spare slots, unsupported removal, middle-clicks and active left-clicks do nothing")
workspaces.press(clickRoot, slots[1], 1, 1, 2)
workspaces.press(clickRoot, slots[4], 1, 1, 2)
assert.deepEqual(workspaceActions.slice(2), [["focus", 2], ["focus", 5]], "left-click still switches or creates desktops")

const tray = load("plugins/bar/widgets/TrayModel.js")
const items = [
  { id: "pinned", status: 1 }, { id: "flyout", status: 1 },
  { id: "hidden", status: 1 }, { id: "passive", status: 0 }
]
const bucket = category => Array.from(
  tray.bucket(items, category, ["pinned"], ["hidden"], () => false, 0), item => item.id
)
assert.deepEqual(bucket("pinned"), ["pinned"])
assert.deepEqual(bucket("drawer"), ["flyout"])
assert.deepEqual(bucket("all"), ["pinned", "flyout", "hidden"])
assert.equal(tray.moveSelection(0, 0, 1, 4, 10), 4)
assert.equal(tray.moveSelection(8, 0, 1, 4, 10), 9)
assert.equal(tray.moveSelection(0, -1, 0, 4, 10), 0)
assert.equal(tray.moveSelection(0, 1, 0, 4, 0), -1)
assert.equal(tray.popupWidth(1, 27, 8, 2, 2), 47)
assert.equal(tray.popupWidth(4, 27, 8, 2, 2), 128)
assert.equal(tray.popupWidth(6, 27, 8, 2, 2), 182)
assert.equal(tray.popupWidth(12, 27, 8, 2, 2), 182)
assert.equal(tray.popupWidth(0, 27, 8, 2, 2), 182)

const config = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "config", "nomarchy", "shell.json"), "utf8"))
const right = config.bar.layout.right.map(item => item.id)
assert.equal(right.indexOf("nomarchy.controls"), right.indexOf("nomarchy.tray") + 1)

const theme = load("services/WallpaperTheme.js")
const colors = {
  surface: "#111111", onSurface: "#eeeeee", primary: "#aabbcc", outline: "#777777",
  surfaceVariant: "#333333", error: "#ff0000", secondary: "#00ff00", tertiary: "#0000ff"
}
assert.equal(theme.palette({ valid: false }, true), "")
assert.equal(theme.palette({ valid: true, dark: false, colors }, true), "")
assert.equal(JSON.parse(theme.palette({ valid: true, dark: true, colors }, true)).accent, "#aabbcc")
colors.primary = "invalid"
assert.equal(theme.palette({ valid: true, dark: true, colors }, true), "")
console.log("Nomarchy Windows search, tooltip, workspaces, tray and palette tests passed")
