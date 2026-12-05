import QtQuick

Item {
  property string path
  property bool watchChanges: false
  property bool printErrors: false
  property bool atomicWrites: false
  property bool preload: false
  property bool blockAllReads: false
  property bool blockLoading: false
  signal fileChanged
  signal loaded
  signal loadFailed
  function reload() {}
  function text() { return "" }
  function setText(value) {}
}
