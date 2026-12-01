import QtQuick

QtObject {
  property var directory: ""
  property string language: I18n.language
  function t(key, fallback) { return fallback !== undefined ? fallback : key }
  function tn(key, count, fallback) { return fallback !== undefined ? fallback : key }
}
