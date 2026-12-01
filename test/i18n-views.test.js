const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("fs")
const os = require("os")
const path = require("path")
const { spawnSync } = require("child_process")

const root = path.join(__dirname, "..")
const qmltestrunner = "/usr/lib/qt6/bin/qmltestrunner"

test("real QuoteTable and DetailView render zh-TW through tr() and formatDate() (offscreen)", { skip: !fs.existsSync(qmltestrunner) && "qmltestrunner not installed" }, () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-i18n-views-"))
  const catalog = fs.readFileSync(path.join(root, "i18n/zh-TW.json"), "utf8")
  let src = fs.readFileSync(path.join(__dirname, "tst_i18n_views.qml"), "utf8")
  src = src.replace('import "../Model.js" as Model', "import " + JSON.stringify(path.join(root, "Model.js")) + " as Model")
  src = src.replace('property string pluginDir: ""', "property string pluginDir: " + JSON.stringify("file://" + root))
  src = src.replace("property var catalog: ({})", "property var catalog: (" + catalog.trim() + ")")
  fs.writeFileSync(path.join(dir, "tst_i18n_views.qml"), src)
  const run = spawnSync(qmltestrunner, ["-import", path.join(__dirname, "stubs"), "-input", path.join(dir, "tst_i18n_views.qml"), "-o", "-,txt"], {
    env: Object.assign({}, process.env, { QT_QPA_PLATFORM: "offscreen", XDG_RUNTIME_DIR: process.env.XDG_RUNTIME_DIR || "/tmp/runtime-ubuntu" }),
    encoding: "utf8",
    timeout: 30000
  })
  const out = (run.stdout || "") + "\n" + (run.stderr || "")
  assert.equal(run.status, 0, out)
  assert.match(run.stdout, /PASS.*test_quoteTableFollowsZhTw/)
  assert.match(run.stdout, /PASS.*test_detailViewFollowsZhTw/)
  // Plain-JS stub panel: Connections/colour warnings are expected; script errors are not.
  assert.doesNotMatch(out, /TypeError|ReferenceError/, out)
})
