const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const vm = require("node:vm")

const read = file => fs.readFileSync(path.join(__dirname, "..", file), "utf8")
const menu = vm.createContext({})
vm.runInContext(read("plugins/menu/MenuModel.js"), menu)
const runAction = read("plugins/menu/Menu.qml").match(/^  function runAction\(action: var\): bool \{([\s\S]*?)^  \}/m)
const requests = []
const controlCenter = {
  pendingAction: "",
  requestAction(action) {
    requests.push(action)
    if (["signOut", "restart", "shutdown"].includes(action) && this.pendingAction !== action) {
      this.pendingAction = action
      return false
    }
    this.pendingAction = ""
    return true
  }
}
const root = {
  opened: true, requestSerial: 7, applySerial: 0, filterText: "power",
  cancel() { this.opened = false; controlCenter.pendingAction = "" },
  openExistingMenu(id) { this.activeMenu = id; this.opened = true },
  applySelected(id, action) { menu.applySelected(this, id, action) }
}
const context = vm.createContext({
  MenuModel: menu, S: { ControlCenter: controlCenter }, root,
  Quickshell: { execDetached() { assert.fail("Session actions must not spawn commands") } }
})
const dispatch = vm.runInContext("(function(action) {" + runAction[1] + "})", context)
root.runAction = dispatch
const shippedMenu = JSON.parse(menu.stripJsonc(read("default/nomarchy/nomarchy-menu.jsonc")))
for (const [id, action] of [
  ["lock", "lock"], ["sleep", "sleep"], ["logout", "signOut"], ["reboot", "restart"], ["shutdown", "shutdown"]
]) {
  const command = shippedMenu["system." + id].action
  assert.equal(menu.sessionAction(command), action)
  root.opened = true
  root.filterText = "power"
  root.applySerial = 0
  menu.applySelected(root, "system." + id, command)
  if (["signOut", "restart", "shutdown"].includes(action)) {
    assert.equal(root.opened, true, "keep the menu open for confirmation")
    assert.equal(root.filterText, "power")
    assert.equal(root.applySerial, 0)
    assert.equal(controlCenter.pendingAction, action)
    menu.applySelected(root, "system." + id, command)
  }
  assert.equal(root.opened, false)
  assert.equal(root.filterText, "")
  assert.equal(root.applySerial, 7)
}
assert.deepEqual(requests, ["lock", "sleep", "signOut", "signOut", "restart", "restart", "shutdown", "shutdown"])
assert.equal(menu.sessionAction("nomarchy-session shutdown & echo custom"), "")
assert.equal(menu.sessionAction("explorer.exe ms-settings:"), "")
const customActions = []
root.opened = true
root.runAction = action => customActions.push({ action, opened: root.opened })
menu.applySelected(root, "custom", "echo custom")
assert.deepEqual(customActions, [{ action: "echo custom", opened: false }])

root.items = { shutdown: { id: "shutdown", parent: "system", kind: "action", action: "nomarchy-session shutdown" } }
root.resolveRoute = id => id
root.opened = false
root.runAction = dispatch
assert.equal(menu.openRoute(root, "shutdown"), "ok")
assert.equal(root.opened, true, "direct action routes must open the menu for confirmation")
assert.equal(root.activeMenu, "system")
root.cancel()
assert.equal(menu.openRoute(root, "shutdown"), "ok")
assert.equal(root.opened, true, "cancelling must require a fresh confirmation")
assert.equal(menu.openRoute(root, "shutdown"), "ok")
assert.equal(root.opened, false)
console.log("Nomarchy native system menu and confirmation tests passed")
