pragma Singleton
import QtQuick

QtObject {
  property string language: "en"
  property string formatLocale: "en-US"
  property string decimal: "."
  property string zeroDigit: "0"
  property bool rightToLeft: false
  function t(key, fallback) { return fallback !== undefined ? fallback : key }
  function tn(key, count, fallback) { return fallback !== undefined ? fallback : key }
  function formatNumber(value, decimals) { return String(value) }
}
