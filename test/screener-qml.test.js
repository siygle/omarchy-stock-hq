const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("fs")
const os = require("os")
const path = require("path")
const { spawn, spawnSync } = require("child_process")

const root = path.join(__dirname, "..")
const qmltestrunner = "/usr/lib/qt6/bin/qmltestrunner"
const skip = !fs.existsSync(qmltestrunner) && "qmltestrunner not installed"
const env = Object.assign({}, process.env, {
  QT_QPA_PLATFORM: "offscreen",
  XDG_RUNTIME_DIR: process.env.XDG_RUNTIME_DIR || "/tmp/runtime-ubuntu"
})
const PNG = Buffer.from(
  "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000d49444154789c6300010000000500010d0a2db40000000049454e44ae426082",
  "hex"
)

test("text-field lifecycle gates, screener page included (offscreen)", { skip }, () => {
  const run = spawnSync(qmltestrunner, ["-input", path.join(__dirname, "tst_textinput_lifecycle.qml"), "-o", "-,txt"], { env, encoding: "utf8", timeout: 20000 })
  assert.equal(run.status, 0, (run.stdout || "") + "\n" + (run.stderr || ""))
  assert.match(run.stdout, /test_screenerFieldsFollowPageAndPhase/)
})

test("real ScreenerView: agent strings are PlainText, load no images, fields live only on the page (offscreen)", { skip }, () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-screener-qml-"))
  const hitLog = path.join(dir, "hits.log")
  const portFile = path.join(dir, "port")
  const serverPath = path.join(dir, "server.js")
  fs.writeFileSync(serverPath, `
const http = require("http")
const fs = require("fs")
const png = Buffer.from(${JSON.stringify(PNG.toString("base64"))}, "base64")
const server = http.createServer((req, res) => {
  fs.appendFileSync(${JSON.stringify(hitLog)}, req.url + "\\n")
  res.writeHead(200, { "Content-Type": "image/png", "Content-Length": png.length })
  res.end(png)
})
server.listen(0, "127.0.0.1", () => fs.writeFileSync(${JSON.stringify(portFile)}, String(server.address().port)))
`)
  const server = spawn(process.execPath, [serverPath], { stdio: "ignore" })
  try {
    const started = Date.now()
    while (!fs.existsSync(portFile)) {
      if (Date.now() - started > 3000) throw new Error("local image server did not start")
      Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 20)
    }
    const url = "http://127.0.0.1:" + fs.readFileSync(portFile, "utf8").trim() + "/evil.png"
    for (const name of ["ScreenerView.qml", "Chip.qml", "Model.js"]) fs.copyFileSync(path.join(root, name), path.join(dir, name))
    fs.writeFileSync(path.join(dir, "tst_screener_view.qml"),
      fs.readFileSync(path.join(__dirname, "tst_screener_view.qml"), "utf8").replace("__IMAGE_URL__", url))
    const run = spawnSync(qmltestrunner, ["-import", path.join(__dirname, "stubs"), "-input", path.join(dir, "tst_screener_view.qml"), "-o", "-,txt"],
      { env, encoding: "utf8", timeout: 30000 })
    const out = (run.stdout || "") + "\n" + (run.stderr || "")
    assert.equal(run.status, 0, out)
    assert.match(run.stdout, /Totals: 10 passed, 0 failed/, out)
    assert.doesNotMatch(out, /TypeError|ReferenceError|Unable to assign/, out)
    const hits = fs.existsSync(hitLog) ? fs.readFileSync(hitLog, "utf8") : ""
    assert.equal(hits, "", "image fetch log:\n" + hits)
  } finally {
    server.kill()
  }
})
