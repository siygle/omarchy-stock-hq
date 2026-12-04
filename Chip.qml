import QtQuick
import qs.Commons
import qs.Commons as Commons

// Small toggle-looking button used for range chips, the currency switch,
// sort headers and agent presets. Colors come from the owning Panel.
Rectangle {
  id: chip

  property var stocks: null
  property string text: ""
  property bool selected: false
  property bool active: true
  property int fontSize: stocks && stocks.fonts ? stocks.fonts.caption : Style.font.caption
  signal clicked(int button)

  readonly property color foreground: chip.stocks ? (chip.stocks.textColor || chip.stocks.barForeground) : Commons.Color.foreground
  readonly property color accent: chip.stocks && chip.stocks.accentColor ? chip.stocks.accentColor : Commons.Color.accent

  width: chipText.implicitWidth + Style.space(12)
  height: chipText.implicitHeight + Style.space(6)
  radius: Style.cornerRadius
  opacity: chip.active ? 1 : 0.45
  color: chip.selected
    ? Style.selectedFillFor(chip.foreground, chip.accent)
    : (chipMouse.containsMouse && chip.active ? Style.hoverFillFor(chip.foreground, chip.accent) : "transparent")

  Text {
    id: chipText
    anchors.centerIn: parent
    // Watchlist names and other chip labels are data, not HTML. AutoText
    // would fetch an <img> embedded in an imported or gist name.
    textFormat: Text.PlainText
    text: chip.text
    color: chip.selected ? chip.foreground : (chip.stocks ? chip.stocks.mutedForeground : chip.foreground)
    font.family: chip.stocks ? chip.stocks.fontFamily : Style.font.family
    font.pixelSize: chip.fontSize
    font.bold: chip.selected
  }

  MouseArea {
    id: chipMouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: chip.active ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: function(mouse) { if (chip.active) chip.clicked(mouse.button) }
  }
}
