const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("fs")
const path = require("path")
const { spawnSync } = require("child_process")

const qmltestrunner = "/usr/lib/qt6/bin/qmltestrunner"
const env = Object.assign({}, process.env, {
  QT_QPA_PLATFORM: "offscreen",
  XDG_RUNTIME_DIR: process.env.XDG_RUNTIME_DIR || "/tmp/runtime-ubuntu"
})

test("every plugin QML file compiles (catches duplicate handlers qmllint misses)", { skip: !fs.existsSync(qmltestrunner) && "qmltestrunner not installed" }, () => {
  const run = spawnSync(qmltestrunner, ["-import", path.join(__dirname, "stubs"), "-input", path.join(__dirname, "tst_compile.qml"), "-o", "-,txt"],
    { env, encoding: "utf8", timeout: 30000 })
  const out = (run.stdout || "") + "\n" + (run.stderr || "")
  assert.equal(run.status, 0, out)
  assert.match(run.stdout, /test_files\(Panel\.qml\)/)
  assert.doesNotMatch(out, /Property value set multiple times/)
})

// Source-level backstop for the same bug: a root-level signal handler or
// property may be assigned only once per object.
test("no QML object assigns the same root handler twice", () => {
  const root = path.join(__dirname, "..")
  for (const file of fs.readdirSync(root).filter((f) => f.endsWith(".qml"))) {
    const lines = fs.readFileSync(path.join(root, file), "utf8").split("\n")
    const seen = {}
    for (const line of lines) {
      const m = /^  (on[A-Z]\w*)\s*:/.exec(line)
      if (!m) continue
      assert.ok(!seen[m[1]], file + ": " + m[1] + " is assigned twice on the root object")
      seen[m[1]] = true
    }
  }
})
