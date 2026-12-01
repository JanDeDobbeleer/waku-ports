pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.UPower
import waku.services as S
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root

  readonly property color contentForeground: bar ? BarValues.foreground(bar) : Commons.Color.foreground
  readonly property string contentFontFamily: bar ? BarValues.fontFamily(bar) : Style.font.family
  moduleName: "nomarchy.power"
  ipcTarget: "nomarchy.power"
  // manageIpc: false so this panel can own the single IpcHandler the target
  // permits — needed for the togglePercentage method below.
  manageIpc: false
  readonly property var batteryInfo: Model.batteryReadings(UPower.displayDevice)
  readonly property var batteryHistory: Model.field(UPower.backend, "batteryHistory") || ({})
  readonly property var historyColumns: Model.field(batteryHistory, "columns") || []
  readonly property var profiles: S.ControlCenter.powerModeAvailable ? Model.profileNames(PowerProfiles.hasPerformanceProfile) : []
  readonly property string activeProfile: Model.profileName(PowerProfiles.profile, profileValues())
  property int profileIndex: 0
  property bool cursorActive: false
  readonly property bool showPercentage: setting("showPercentage", false) === true
  // With the percentage shown the button paints a text block wider than an
  // icon, so the open-panel mark takes the painted width instead of the
  // icon-sized fraction of the slot the fallback assumes.
  readonly property real openPanelIndicatorWidth: showPercentage && !button.vertical ? button.glyphPaintedWidth : 0
  readonly property bool batteryPresent: {
    var device = UPower.displayDevice
    return !!(device && device.isPresent)
  }

  function upowerStates(): var {
    return {
      Charging: UPowerDeviceState.Charging,
      Discharging: UPowerDeviceState.Discharging,
      FullyCharged: UPowerDeviceState.FullyCharged,
      PendingCharge: UPowerDeviceState.PendingCharge
    }
  }

  function profileValues(): var {
    return {
      PowerSaver: PowerProfile.PowerSaver,
      Balanced: PowerProfile.Balanced,
      Performance: PowerProfile.Performance
    }
  }

  function selectProfileByDelta(delta: int): void {
    profileIndex = Model.selectProfileIndex(profileIndex, delta, profiles)
  }

  function activateSelectedProfile(): void {
    if (profileIndex < 0 || profileIndex >= Model.sequenceLength(profiles)) return
    setProfile(Model.sequenceItem(profiles, profileIndex))
  }

  function batteryIcon(): string {
    var device = UPower.displayDevice
    return Model.batteryIcon(device, root.discharging, upowerStates())
  }

  function modeLabel(): string {
    var device = UPower.displayDevice
    return Model.modeLabel(device, root.discharging, upowerStates(), Commons.I18n.translator())
  }

  function profileIcon(name: string): string {
    return Model.profileIcon(name)
  }

  readonly property bool fullyCharged: {
    var device = UPower.displayDevice
    return device && device.isPresent && device.state === UPowerDeviceState.FullyCharged && !root.chargeThresholdActive
  }
  readonly property bool discharging: {
    var device = UPower.displayDevice
    return !!(device && device.isPresent && UPower.onBattery)
  }
  readonly property bool chargeThresholdActive: {
    var device = UPower.displayDevice
    return Model.chargeThresholdActive(device, root.discharging, upowerStates())
  }
  readonly property bool batteryFull: fullyCharged || (!root.discharging && batteryFraction >= 1)
  readonly property bool batteryFlowIdle: batteryFull || chargeThresholdActive

  // 0..1 charge level, used by the visual progress bar.
  readonly property real batteryFraction: {
    var d = UPower.displayDevice
    return Model.batteryFraction(d)
  }

  readonly property bool charging: {
    var d = UPower.displayDevice
    return d && d.isPresent && !UPower.onBattery && !root.batteryFlowIdle
  }

  readonly property color batteryFillColor: {
    return root.contentForeground
  }

  // Cute agent-flavored phrases shown in the hero status line, rotated on a
  // timer so the panel feels alive when current is flowing (either direction).
  readonly property var chargingPhrases: [
    Commons.I18n.t("power.chargingPhrase1"),
    Commons.I18n.t("power.chargingPhrase2"),
    Commons.I18n.t("power.chargingPhrase3"),
    Commons.I18n.t("power.chargingPhrase4"),
    Commons.I18n.t("power.chargingPhrase5"),
    Commons.I18n.t("power.chargingPhrase6"),
    Commons.I18n.t("power.chargingPhrase7"),
    Commons.I18n.t("power.chargingPhrase8"),
    Commons.I18n.t("power.chargingPhrase9")
  ]
  readonly property var onBatteryPhrases: [
    Commons.I18n.t("power.dischargingPhrase1"),
    Commons.I18n.t("power.dischargingPhrase2"),
    Commons.I18n.t("power.dischargingPhrase3"),
    Commons.I18n.t("power.dischargingPhrase4"),
    Commons.I18n.t("power.dischargingPhrase5"),
    Commons.I18n.t("power.dischargingPhrase6"),
    Commons.I18n.t("power.dischargingPhrase7"),
    Commons.I18n.t("power.dischargingPhrase8"),
    Commons.I18n.t("power.dischargingPhrase9")
  ]
  property int phraseIndex: 0

  // Whichever list is "active" given the current power state.
  readonly property var activePhrases: {
    if (fullyCharged) return []
    if (charging) return chargingPhrases
    if (discharging) return onBatteryPhrases
    return []
  }
  readonly property bool rotatingPhrases: Model.sequenceLength(activePhrases) > 0

  // The battery script's readings in the current language's digits; the
  // time field already comes translated, so it is shown as it arrives.
  function reading(raw: var): string {
    return Model.localizeReading(raw, Commons.I18n.numberFormatter())
  }

  readonly property string heroStatusText: {
    if (fullyCharged) return Commons.I18n.t("power.fullyCharged")
    if (rotatingPhrases) return activePhrases[phraseIndex % Model.sequenceLength(activePhrases)]
    return modeLabel()
  }

  function setProfile(profile: string): void {
    if (!profile) return
    PowerProfiles.profile = Model.profileValue(profile, profileValues())
  }

  function togglePercentage(): void {
    root.settings = Object.assign({}, root.settings, { showPercentage: !root.showPercentage })
    if (BarValues.hasShell(root.bar)) BarValues.updateEntryInline(root.bar, root.moduleName, root.settings)
  }

  Commons.ShellIpc {
    target: "nomarchy.power"

    function open() { root.open() }
    function close() { root.close() }
    function show() { root.open() }
    function hide() { root.close() }
    function toggle() { root.toggle() }
    function togglePercentage(): void { root.togglePercentage() }
  }

  onOpenedChanged: {
    if (opened) {
      if (!batteryPresent) {
        // Deferred: closing here writes the very property whose change
        // is being notified, which QML reports as a binding loop for
        // Panel.opened on every open attempt without a battery.
        Qt.callLater(function() { root.close() })
        return
      }

      S.ControlCenter.refresh()
      Model.refreshHistory(UPower.backend)
      let idx = profiles.indexOf(activeProfile)
      profileIndex = idx >= 0 ? idx : 0
      cursorActive = false
    }
  }

  onBatteryPresentChanged: if (!batteryPresent) close()

  visible: batteryPresent
  implicitWidth: batteryPresent ? button.implicitWidth : 0
  implicitHeight: batteryPresent ? button.implicitHeight : 0

  Timer {
    interval: 5000
    running: root.opened && root.batteryPresent
    repeat: true
    onTriggered: S.ControlCenter.refresh()
  }

  Timer {
    interval: 60000
    running: root.opened && root.batteryPresent
    repeat: true
    onTriggered: Model.refreshHistory(UPower.backend)
  }

  // Rotate the status phrase while the panel is open and we're in a
  // rotating state (charging or on battery). The text swap is wrapped in a
  // fade so the changeover reads as one organism rather than a hard cut.
  Timer {
    id: phraseTimer
    interval: 2800
    running: root.opened && root.rotatingPhrases
    repeat: true
    triggeredOnStart: false
    onTriggered: phraseSwap.restart()
  }

  SequentialAnimation {
    id: phraseSwap
    PropertyAnimation {
      target: panel.loadedContent ? Model.field(panel.loadedContent, "statusText") : null; property: "opacity"
      to: 0.0; duration: Style.duration(150); easing.type: Easing.OutCubic
    }
    ScriptAction {
      script: {
        var n = Model.sequenceLength(root.activePhrases)
        if (n > 0) root.phraseIndex = (root.phraseIndex + 1) % n
      }
    }
    PropertyAnimation {
      target: panel.loadedContent ? Model.field(panel.loadedContent, "statusText") : null; property: "opacity"
      to: 1.0; duration: Style.duration(200); easing.type: Easing.OutCubic
    }
  }

  // If we leave a rotating state mid-swap, halt the animation and snap back
  // to full opacity so "FULLY CHARGED" is legible immediately rather than
  // appearing dimmed.
  Connections {
    target: root
    function onRotatingPhrasesChanged() {
      if (!root.rotatingPhrases) {
        phraseSwap.stop()
        if (panel.loadedContent) Model.setContentOpacity(panel.loadedContent, "statusText", 1.0)
      }
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.batteryIcon()
    labelText: root.showPercentage && !vertical ? Commons.I18n.formatNumber(Math.round(root.batteryFraction * 100)) + "%" : ""
    slotSize: Style.bar.iconSlot * (root.showPercentage && !vertical ? 2 : 1)
    tooltipText: ""
    onPressed: function(b) {
      if (!root.batteryPresent) return
      if (b === Qt.RightButton) root.togglePercentage()
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened && root.batteryPresent
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(380), undefined)
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, undefined)

    panelContent: LazyContent {}

    component LazyContent: PanelKeyCatcher {
      id: keyCatcher
      final property alias statusText: heroStatus
      anchors.fill: parent
      implicitHeight: column.implicitHeight
      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) { root.cursorActive = true; return }
        if (dx !== 0) root.selectProfileByDelta(dx)
        else if (dy !== 0) root.selectProfileByDelta(dy)
      }
      onActivateRequested: if (root.cursorActive) root.activateSelectedProfile()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(14)

        // ---------- Hero: battery icon · title/status · percentage ----------
        Item {
          width: parent.width
          implicitHeight: Math.max(heroIcon.implicitHeight, heroLabels.implicitHeight, heroPercent.implicitHeight)

          Text {
            id: heroIcon
            textFormat: Text.PlainText
            text: root.batteryIcon()
            color: root.contentForeground
            font.family: root.contentFontFamily
            font.pixelSize: Style.font.display
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            Behavior on color { ColorAnimation { duration: Style.duration(200) } }
          }

          Column {
            id: heroLabels
            anchors.left: heroIcon.right
            anchors.leftMargin: Style.space(14)
            anchors.right: heroPercent.left
            anchors.rightMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(2)

            Text {
              text: Commons.I18n.t("power.battery")
              textFormat: Text.PlainText
              color: root.contentForeground
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.title
              font.bold: true
              elide: Text.ElideRight
              width: parent.width
            }

            Text {
              id: heroStatus
              textFormat: Text.PlainText
              text: root.heroStatusText.toUpperCase()
              color: Qt.darker(root.contentForeground, 1.4)
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              font.letterSpacing: 1.2
              elide: Text.ElideRight
              width: parent.width
            }
          }

          Text {
            id: heroPercent
            textFormat: Text.PlainText
            text: root.reading(Model.field(root.batteryInfo, "percentage")) || "—"
            color: root.contentForeground
            font.family: root.contentFontFamily
            font.pixelSize: Style.font.displayLarge
            font.bold: true
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            Behavior on color { ColorAnimation { duration: Style.duration(200) } }
          }
        }

        // ---------- Battery progress bar ----------
        Item {
          width: parent.width
          implicitHeight: Style.space(8)

          Rectangle {
            id: barTrack
            anchors.fill: parent
            radius: height / 2
            color: Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, 0.12)
          }

          Rectangle {
            id: barFill
            anchors.left: barTrack.left
            anchors.verticalCenter: barTrack.verticalCenter
            height: barTrack.height
            radius: barTrack.radius
            color: root.batteryFillColor
            width: Math.max(barTrack.height, barTrack.width * root.batteryFraction)

            Behavior on width { NumberAnimation { duration: Style.duration(320); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Style.duration(220) } }

            // Subtle pulse while charging — visible signal that energy is flowing in.
            SequentialAnimation on opacity {
              running: root.charging && !root.fullyCharged && root.opened && !Style.reduceMotion
              loops: Animation.Infinite
              alwaysRunToEnd: true
              NumberAnimation { from: 1.0; to: 0.55; duration: Style.duration(950); easing.type: Easing.InOutSine }
              NumberAnimation { from: 0.55; to: 1.0; duration: Style.duration(950); easing.type: Easing.InOutSine }
            }
          }
        }

        // ---------- Stats ----------
        // Visibility is intentionally only gated by "we've ever loaded data" so
        // the section never collapses mid-transition. fullyCharged is *not* part
        // of the condition: UPower briefly reports FullyCharged on plug-in when
        // the battery sits above the charge-control start threshold, and we
        // refuse to flicker the whole panel for that ~1s window.
        Row {
          id: statsRow
          visible: Model.field(root.batteryInfo, "percentage") !== undefined
          width: parent.width
          spacing: Style.space(20)

          Column {
            width: (statsRow.width - statsRow.spacing) / 2
            spacing: Style.spacing.labelGap
            InfoPair { label: Commons.I18n.t("power.batterySize"); value: root.reading(Model.field(root.batteryInfo, "size")) }
            InfoPair {
              visible: Model.field(root.batteryInfo, "health") !== undefined
              label: Commons.I18n.t("power.batteryHealth")
              value: root.reading(Model.field(root.batteryInfo, "health"))
            }
          }

          Column {
            width: (statsRow.width - statsRow.spacing) / 2
            spacing: Style.spacing.labelGap
            InfoPair {
              label: root.chargeThresholdActive ? Commons.I18n.t("power.chargeLimit") : (root.discharging ? Commons.I18n.t("power.timeLeft") : Commons.I18n.t("power.timeToFull"))
              value: root.chargeThresholdActive ? (root.reading(Model.field(root.batteryInfo, "threshold")) || "-") : (root.batteryFlowIdle ? "-" : (root.reading(Model.field(root.batteryInfo, "time")) || "—"))
            }
            InfoPair {
              label: root.chargeThresholdActive ? Commons.I18n.t("power.batteryState") : (root.discharging ? Commons.I18n.t("power.discharging") : Commons.I18n.t("power.charging"))
              value: root.chargeThresholdActive ? Commons.I18n.t("power.holding") : (root.batteryFull ? "-" : root.reading(Model.field(root.batteryInfo, "rate")))
            }
          }
        }

        PanelSeparator {
          visible: Model.sequenceLength(root.historyColumns) > 0
          foreground: root.contentForeground
        }

        Column {
          visible: Model.sequenceLength(root.historyColumns) > 0
          width: parent.width
          spacing: Style.space(10)

          PanelSectionHeader {
            text: Commons.I18n.t("power.batteryHistory")
            foreground: root.contentForeground
            fontFamily: root.contentFontFamily
          }

          Row {
            id: historyChart
            width: parent.width
            height: Style.space(55)
            spacing: Style.space(1)

            Repeater {
              model: root.historyColumns
              Item {
                id: historySlot
                required property var modelData
                width: (historyChart.width - historyChart.spacing * 23) / 24
                height: historyChart.height
                readonly property real level: Number(Model.field(modelData, "level"))
                readonly property real plugged: Number(Model.field(modelData, "plugged"))
                readonly property bool measured: Model.field(modelData, "measured") === true
                Rectangle {
                  anchors.bottom: powerLine.top
                  width: parent.width
                  height: historySlot.level >= 0 ? Math.max(Style.space(1), (historySlot.height - powerLine.height - Style.space(2)) * historySlot.level) : 0
                  color: Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, historySlot.measured ? 1 : 0.4)
                  radius: Style.space(1)
                }
                Rectangle {
                  id: powerLine
                  anchors.bottom: parent.bottom
                  width: parent.width
                  height: Style.space(3)
                  color: Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, 0.15)
                  Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, historySlot.plugged / 3600))
                    height: parent.height
                    color: root.contentForeground
                  }
                }
              }
            }
          }

          Row {
            id: historySummary
            width: parent.width
            spacing: Style.space(20)
            InfoPair {
              width: (historySummary.width - historySummary.spacing) / 2
              label: Commons.I18n.t("power.active24h")
              value: Model.historyDuration(Model.field(root.batteryHistory, "activeSeconds"), Commons.I18n.numberFormatter())
            }
            InfoPair {
              width: (historySummary.width - historySummary.spacing) / 2
              label: Commons.I18n.t("power.used24h")
              value: Commons.I18n.formatNumber(Math.round(Number(Model.field(root.batteryHistory, "usedPercent") || 0))) + "%"
            }
          }
        }

        // ---------- Power profile picker ----------
        // The Windows power modes, through the engine's PowerProfiles.
        PanelSeparator {
          visible: Model.sequenceLength(root.profiles) > 0
          foreground: root.contentForeground
        }

        Column {
          visible: Model.sequenceLength(root.profiles) > 0
          width: parent.width
          spacing: Style.space(10)

          PanelSectionHeader {
            text: Commons.I18n.t("power.modeTitle")
            foreground: root.contentForeground
            fontFamily: root.contentFontFamily
          }

          Column {
            id: profileRow
            width: parent.width
            spacing: Style.space(6)

            Repeater {
              model: root.profiles
              Button {
                required property var modelData
                required property int index
                width: profileRow.width
                leftAlign: true
                iconText: root.profileIcon(String(modelData))
                iconSize: Style.font.title
                text: Model.profileLabel(modelData, Commons.I18n.translator())
                fontSize: Style.font.bodySmall
                foreground: root.contentForeground
                fontFamily: root.contentFontFamily
                horizontalPadding: Style.spacing.controlPaddingX
                verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
                bordered: true
                active: root.activeProfile === modelData
                hasCursor: root.cursorActive && root.profileIndex === index
                onClicked: root.setProfile(modelData)
                onHovered: function(h) {
                  if (h) {
                    root.cursorActive = true
                    root.profileIndex = index
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  component InfoPair: Row {
    id: infoPair
    property string label: ""
    property string value: ""

    width: parent.width
    spacing: Style.space(8)

    InfoLabel { text: infoPair.label }
    Item { width: Math.max(0, infoPair.width - infoPair.children[0].implicitWidth - infoPair.children[2].implicitWidth - infoPair.spacing * 2); height: 1 }
    InfoValue { text: infoPair.value }
  }

  component InfoLabel: Text {
    textFormat: Text.PlainText
    color: root.contentForeground
    opacity: 0.6
    font.family: root.contentFontFamily
    font.pixelSize: Style.font.bodySmall
  }

  component InfoValue: Text {
    textFormat: Text.PlainText
    color: root.contentForeground
    font.family: root.contentFontFamily
    font.pixelSize: Style.font.bodySmall
  }
}
