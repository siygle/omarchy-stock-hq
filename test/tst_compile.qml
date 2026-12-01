import QtQuick
import QtTest

// Compiles each plugin file against the stubs without instantiating it.
// qmllint misses some fatal compile errors, e.g. a second root
// onOpenedChanged ("Property value set multiple times"), which made the
// panel Loader fail and left the bar widget empty after a restart.
TestCase {
  name: "Compile"

  function test_files_data() {
    return ["Panel.qml", "QuoteTable.qml", "DetailView.qml", "ScreenerView.qml", "SettingsView.qml",
      "Strings.qml", "GistSync.qml", "ScreenerJob.qml", "AgentRunner.qml", "Chip.qml",
      "RangeBar.qml", "SeriesCanvas.qml", "StdinProcess.qml"].map(function(f) {
      return { tag: f, url: Qt.resolvedUrl("../" + f) }
    })
  }

  function test_files(row) {
    var component = Qt.createComponent(row.url, Component.PreferSynchronous)
    verify(component.status === Component.Ready, row.tag + ": " + component.errorString())
  }
}
