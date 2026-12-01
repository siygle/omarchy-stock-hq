import QtQuick

Item {
  property var command
  property bool running: false
  property bool stdinEnabled: false
  property var stdout
  property var stderr
  signal started()
  signal exited(int exitCode)
  function start(args) {}
  function write(data) {}
}
