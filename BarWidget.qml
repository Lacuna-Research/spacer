import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// An empty gap in the bar. Right click opens a card with a width slider
// (5 to 50 px in steps of 5), a choice of divider drawn in the gap, and rows
// to add another spacer beside it or remove this one. Each spacer keeps its
// own settings under its own "key" in shell.json, written by spacer.sh, since
// several of them share the id lacuna.spacer.
BarWidget {
  id: root
  moduleName: "lacuna.spacer"

  readonly property int stepPx: 5
  readonly property int steps: 10

  // Settings come from shell.json: keep only what is well formed.
  readonly property string instanceKey: {
    var k = String(setting("key", ""))
    return /^[a-z0-9]{1,32}$/.test(k) ? k : "-"
  }
  readonly property int savedWidth: clampWidth(Number(setting("width", 20)))
  // While the slider is being dragged the gap follows it before it is saved.
  property int previewWidth: -1
  readonly property int span: previewWidth > 0 ? previewWidth : savedWidth

  // The marks a spacer can draw, in the order the card shows them. Names are
  // what shell.json stores; spacer.sh accepts only these.
  readonly property var dividers: [
    { name: "none", glyph: "" },
    { name: "pipe", glyph: "│" },
    { name: "thick", glyph: "┃" },
    { name: "double", glyph: "║" },
    { name: "dot-small", glyph: "·" },
    { name: "dot", glyph: "•" },
    { name: "dots", glyph: "⋮" },
    { name: "slashes", glyph: "//" },
    { name: "backslashes", glyph: "\\\\" }
  ]
  function dividerGlyph(name) {
    for (var i = 0; i < dividers.length; i++) if (dividers[i].name === name) return dividers[i].glyph
    return ""
  }
  readonly property string savedDivider: {
    var d = String(setting("divider", "none"))
    for (var i = 0; i < dividers.length; i++) if (dividers[i].name === d) return d
    return "none"
  }
  // Shown at once on a click, before the write to shell.json comes back.
  property string previewDivider: ""
  readonly property string divider: previewDivider !== "" ? previewDivider : savedDivider
  readonly property string glyph: dividerGlyph(divider)
  onSavedDividerChanged: previewDivider = ""

  function setDivider(name) {
    if (name === divider) return
    previewDivider = name
    runScript("divider " + name)
  }

  property bool popupOpen: false
  function close() { popupOpen = false; previewWidth = -1 }

  function clampWidth(value) {
    if (!isFinite(value)) return 20
    var n = Math.round(value / stepPx) * stepPx
    return Math.max(stepPx, Math.min(stepPx * steps, n))
  }

  readonly property string scriptPath:
    decodeURIComponent(Qt.resolvedUrl("spacer.sh").toString().replace(/^file:\/\//, ""))

  function runScript(args) {
    if (root.bar) root.bar.run("bash '" + scriptPath.replace(/'/g, "'\\''") + "' " + instanceKey + " " + args)
  }

  onSavedWidthChanged: previewWidth = -1

  // A mark wider than the gap widens it to fit, rather than spill onto the
  // widgets beside it.
  readonly property real extent: glyph !== ""
    ? Math.max(span, Math.ceil(mark.implicitWidth) + Style.space(4)) : span

  implicitWidth: vertical ? barSize : extent
  implicitHeight: vertical ? extent : barSize

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    // A button with no label hides itself, and a hidden button gets no
    // clicks; the gap is this button's content, so keep it shown.
    hasVisualContent: true
    fixedWidth: root.vertical ? root.barSize : root.extent
    fixedHeight: root.vertical ? root.extent : root.barSize
    pressFeedbackButtons: Qt.NoButton
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.popupOpen = !root.popupOpen
    }
  }

  // A faint mark only while pointed at or being edited, so the gap can be found.
  Rectangle {
    anchors.fill: parent
    anchors.margins: Style.space(3)
    radius: Style.cornerRadius
    color: Style.hoverFill
    opacity: button.tooltipHovered || root.popupOpen ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
  }

  // The divider, in the bar's own font and a dimmed foreground; turned on its
  // side on a vertical bar so a pipe still runs across the bar.
  Text {
    id: mark
    anchors.centerIn: parent
    visible: root.glyph !== ""
    textFormat: Text.PlainText
    text: root.glyph
    color: button.foreground
    opacity: 0.5
    rotation: root.vertical ? 90 : 0
    font.family: root.bar && root.bar.fontFamily ? root.bar.fontFamily : Style.font.family
    font.pixelSize: Style.font.body
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(240))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      Text {
        textFormat: Text.PlainText
        text: strings.t("width").arg(Commons.I18n.formatNumber(root.span))
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
      }

      PanelSlider {
        width: parent.width
        bar: root.bar
        minimum: 1
        maximum: root.steps
        step: 1
        integer: true
        tickCount: root.steps
        value: root.savedWidth / root.stepPx
        onMoved: function(v) { root.previewWidth = Math.round(v) * root.stepPx }
        onReleased: function(v) {
          var next = Math.round(v) * root.stepPx
          root.previewWidth = next
          if (next !== root.savedWidth) root.runScript("width " + next)
        }
      }

      Text {
        topPadding: Style.space(4)
        textFormat: Text.PlainText
        text: strings.t("divider")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
      }

      Grid {
        id: dividerGrid
        width: parent.width
        columns: 3
        spacing: Style.space(4)

        Repeater {
          model: root.dividers
          Button {
            required property var modelData
            width: (dividerGrid.width - dividerGrid.spacing * (dividerGrid.columns - 1)) / dividerGrid.columns
            text: modelData.glyph !== "" ? modelData.glyph : strings.t("none")
            fontFamily: modelData.glyph !== "" && root.bar && root.bar.fontFamily
              ? root.bar.fontFamily : Style.font.family
            foreground: Commons.Color.popups.text
            bordered: true
            selected: root.divider === modelData.name
            onClicked: root.setDivider(modelData.name)
          }
        }
      }

      PopupMenuRow {
        text: strings.t("add")
        onTriggered: { root.runScript("add"); root.close() }
      }

      PopupMenuRow {
        text: strings.t("remove")
        onTriggered: { root.runScript("remove"); root.close() }
      }
    }
  }
}
