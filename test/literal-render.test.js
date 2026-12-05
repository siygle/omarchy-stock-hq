const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("fs")
const os = require("os")
const path = require("path")
const { spawn, spawnSync } = require("child_process")

const PNG = Buffer.from(
  "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000d49444154789c6300010000000500010d0a2db40000000049454e44ae426082",
  "hex"
)

test("plain text renders a markup-shaped watchlist name and does not fetch its image", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-literal-"))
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
server.listen(0, "127.0.0.1", () => {
  fs.writeFileSync(${JSON.stringify(portFile)}, String(server.address().port))
})
`)
  const server = spawn(process.execPath, [serverPath], { stdio: "ignore" })
  const started = Date.now()
  while (!fs.existsSync(portFile)) {
    if (Date.now() - started > 3000) throw new Error("local image server did not start")
    Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 20)
  }
  const port = fs.readFileSync(portFile, "utf8").trim()
  const url = "http://127.0.0.1:" + port + "/chip.png"
  const name = '台積電 <img src="' + url + '" alt="chip"> 觀察 A&B'
  const qmlPath = path.join(dir, "literal.qml")
  fs.writeFileSync(qmlPath, `
import QtQuick
import QtTest

TestCase {
  name: "LiteralName"
  when: windowShown
  visible: true
  width: 640
  height: 120

  property string labelText: ${JSON.stringify(name)}

  Text {
    id: literal
    textFormat: Text.PlainText
    text: labelText
    font.pixelSize: 14
  }

  function test_literalNameDoesNotLoadAnImage() {
    wait(400)
    compare(literal.text, labelText)
    verify(literal.implicitWidth > 0)
    verify(literal.text.indexOf("台積電") >= 0)
    verify(literal.text.indexOf("<img") >= 0)
    verify(literal.text.indexOf("觀察") >= 0)
    verify(literal.text.indexOf("A&B") >= 0)
  }
}
`)
  const run = spawnSync("/usr/lib/qt6/bin/qmltestrunner", ["-input", qmlPath, "-o", "-,txt"], {
    env: Object.assign({}, process.env, {
      QT_QPA_PLATFORM: "offscreen",
      XDG_RUNTIME_DIR: process.env.XDG_RUNTIME_DIR || "/tmp/runtime-ubuntu"
    }),
    encoding: "utf8",
    timeout: 20000
  })
  server.kill()
  const hits = fs.existsSync(hitLog) ? fs.readFileSync(hitLog, "utf8") : ""
  assert.equal(run.status, 0, (run.stdout || "") + "\n" + (run.stderr || "") + "\n" + (run.error || ""))
  assert.equal(hits.includes("chip.png"), false, "image fetch log:\n" + hits)
})

test("the cached prompt label renders as plain text and does not fetch its image", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-status-"))
  const hitLog = path.join(dir, "hits.log")
  const portFile = path.join(dir, "port")
  const serverPath = path.join(dir, "server.js")
  fs.writeFileSync(serverPath, `
const http = require("http")
const fs = require("fs")
const png = Buffer.from(${JSON.stringify(PNG.toString("base64"))}, "base64")
http.createServer((req, res) => {
  fs.appendFileSync(${JSON.stringify(hitLog)}, req.url + "\\n")
  res.writeHead(200, { "Content-Type": "image/png", "Content-Length": png.length })
  res.end(png)
}).listen(0, "127.0.0.1", function() { fs.writeFileSync(${JSON.stringify(portFile)}, String(this.address().port)) })
`)
  const server = spawn(process.execPath, [serverPath], { stdio: "ignore" })
  const started = Date.now()
  while (!fs.existsSync(portFile)) {
    if (Date.now() - started > 3000) throw new Error("local image server did not start")
    Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 20)
  }
  const url = "http://127.0.0.1:" + fs.readFileSync(portFile, "utf8").trim() + "/status.png"
  const label = 'Saved <img src="' + url + '">'
  const qmlPath = path.join(dir, "status.qml")
  fs.writeFileSync(qmlPath, `
import QtQuick
import QtTest

TestCase {
  name: "StatusLabel"
  when: windowShown
  visible: true
  width: 640
  height: 80

  Text { id: safe; textFormat: Text.PlainText; text: ${JSON.stringify(label)} }
  Text { id: raw; y: 30; text: ${JSON.stringify(label)} }

  function test_plainLabelLoadsNothing() {
    wait(600)
    compare(safe.text, ${JSON.stringify(label)})
    verify(safe.implicitWidth > 0)
  }
}
`)
  const run = spawnSync("/usr/lib/qt6/bin/qmltestrunner", ["-input", qmlPath, "-o", "-,txt"], {
    env: Object.assign({}, process.env, {
      QT_QPA_PLATFORM: "offscreen",
      XDG_RUNTIME_DIR: process.env.XDG_RUNTIME_DIR || "/tmp/runtime-ubuntu"
    }),
    encoding: "utf8",
    timeout: 20000
  })
  server.kill()
  const hits = fs.existsSync(hitLog) ? fs.readFileSync(hitLog, "utf8") : ""
  assert.equal(run.status, 0, (run.stdout || "") + "\n" + (run.stderr || ""))
  assert.ok(hits.includes("/status.png"), "control did not fetch; harness blind:\n" + hits)
  const count = hits.split("/status.png").length - 1
  assert.equal(count, 1, "plain label also fetched:\n" + hits)
  fs.rmSync(dir, { recursive: true, force: true })
})

test("agent answers render as Markdown without fetching images or inline HTML", () => {
  const Model = require("../Model.js")
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-md-"))
  const hitLog = path.join(dir, "hits.log")
  const portFile = path.join(dir, "port")
  const serverPath = path.join(dir, "server.js")
  fs.writeFileSync(serverPath, `
const http = require("http")
const fs = require("fs")
const png = Buffer.from(${JSON.stringify(PNG.toString("base64"))}, "base64")
http.createServer((req, res) => {
  fs.appendFileSync(${JSON.stringify(hitLog)}, req.url + "\\n")
  res.writeHead(200, { "Content-Type": "image/png", "Content-Length": png.length })
  res.end(png)
}).listen(0, "127.0.0.1", function() { fs.writeFileSync(${JSON.stringify(portFile)}, String(this.address().port)) })
`)
  const server = spawn(process.execPath, [serverPath], { stdio: "ignore" })
  const started = Date.now()
  while (!fs.existsSync(portFile)) {
    if (Date.now() - started > 3000) throw new Error("local image server did not start")
    Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 20)
  }
  const base = "http://127.0.0.1:" + fs.readFileSync(portFile, "utf8").trim()
  const answer = [
    "# Take", "",
    "![inline](" + base + "/md-inline.png)",
    "![ref][r]", "",
    "[r]: " + base + "/md-ref.png", "",
    '<img src="' + base + '/html-img.png">',
    "\\![escaped](" + base + "/md-escaped.png)",
    "[source](https://example.com/report)"
  ].join("\n")
  const control = "![control](" + base + "/control.png)"
  const qmlPath = path.join(dir, "markdown.qml")
  fs.writeFileSync(qmlPath, `
import QtQuick
import QtTest

TestCase {
  name: "AgentMarkdown"
  when: windowShown
  visible: true
  width: 640
  height: 400

  Text { id: safe; width: 600; textFormat: Text.MarkdownText; text: ${JSON.stringify(Model.agentMarkdown(answer))} }
  Text { id: raw; y: 200; width: 600; textFormat: Text.MarkdownText; text: ${JSON.stringify(control)} }

  function test_answerLoadsNoResource() {
    wait(800)
    verify(safe.implicitHeight > 0)
    verify(safe.text.indexOf("](https://example.com/report)") >= 0)
  }
}
`)
  const run = spawnSync("/usr/lib/qt6/bin/qmltestrunner", ["-input", qmlPath, "-o", "-,txt"], {
    env: Object.assign({}, process.env, {
      QT_QPA_PLATFORM: "offscreen",
      XDG_RUNTIME_DIR: process.env.XDG_RUNTIME_DIR || "/tmp/runtime-ubuntu"
    }),
    encoding: "utf8",
    timeout: 20000
  })
  server.kill()
  const hits = fs.existsSync(hitLog) ? fs.readFileSync(hitLog, "utf8") : ""
  assert.equal(run.status, 0, (run.stdout || "") + "\n" + (run.stderr || "") + "\n" + (run.error || ""))
  // The unsanitized control proves this harness would see a fetch.
  assert.ok(hits.includes("/control.png"), "control image was not fetched; harness cannot detect loads:\n" + hits)
  for (const p of ["md-inline", "md-ref", "html-img", "md-escaped"]) assert.equal(hits.includes(p), false, p + " fetched:\n" + hits)
  fs.rmSync(dir, { recursive: true, force: true })
})
