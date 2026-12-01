const test = require("node:test")
const assert = require("node:assert/strict")
const Model = require("../Model.js")

const forbidden = /yolo|dangerously|skip-permissions|auto-approve|full-auto|always-approve|approve-for-me/i

test("provider mapping uses the approved argv and no auto-approve flags", () => {
  assert.deepEqual(Model.providerTakeCommand("claude"), Model.DEFAULT_AGENT_COMMAND)
  assert.deepEqual(Model.providerScreenerCommand("claude"), Model.SCREENER_DEFAULT_COMMAND)
  assert.deepEqual(Model.providerTakeCommand("codex"), ["codex", "exec", "--search", "-"])
  assert.deepEqual(Model.providerScreenerCommand("codex"),
    ["codex", "exec", "--sandbox", "workspace-write", "--search", "-"])
  for (const id of Model.AGENT_PROVIDER_IDS) {
    for (const argv of [Model.providerTakeArgv(id), Model.providerScreenerArgv(id)]) {
      assert.equal(argv[0], id, "PATH binary is the provider id")
      assert.doesNotMatch(argv.join(" "), forbidden)
      assert.ok(!argv.includes("--model"))
    }
  }
})

test("normalizeAgentProvider accepts only claude, codex, custom", () => {
  assert.equal(Model.normalizeAgentProvider("Claude"), "claude")
  assert.equal(Model.normalizeAgentProvider("  CODEX  "), "codex")
  assert.equal(Model.normalizeAgentProvider("custom"), "custom")
  assert.equal(Model.normalizeAgentProvider("pi"), "")
  assert.equal(Model.normalizeAgentProvider(""), "")
  assert.equal(Model.normalizeAgentProvider(null), "")
})

test("resolvedAgentProvider: unset follows stock Claude, or custom when old commands were set", () => {
  assert.equal(Model.resolvedAgentProvider(null, null, null), "claude")
  assert.equal(Model.resolvedAgentProvider("", null, null), "claude")
  assert.equal(Model.resolvedAgentProvider(null, Model.DEFAULT_AGENT_COMMAND, null), "claude")
  assert.equal(Model.resolvedAgentProvider(null, ["codex", "exec"], null), "custom")
  assert.equal(Model.resolvedAgentProvider(null, null, ["codex", "exec", "--full-auto"]), "custom")
  assert.equal(Model.resolvedAgentProvider(null, "", ""), "claude")
  assert.equal(Model.resolvedAgentProvider("codex", ["codex", "exec"], null), "codex")
  assert.equal(Model.resolvedAgentProvider("custom", null, null), "custom")
  assert.equal(Model.resolvedAgentProvider("claude", ["codex", "exec"], null), "claude")
})

test("explicit claude/codex ignore leftover custom command settings", () => {
  assert.deepEqual(Model.providerTakeCommand("codex", ["claude", "-p"]), Model.CODEX_TAKE_COMMAND)
  assert.deepEqual(Model.providerScreenerCommand("codex", ["claude", "-p"], ["other"]), Model.CODEX_SCREENER_COMMAND)
  assert.deepEqual(Model.providerTakeCommand("claude", ["codex", "exec"]), Model.DEFAULT_AGENT_COMMAND)
  assert.deepEqual(Model.providerScreenerCommand("claude", ["codex", "exec"], ["x"]), Model.SCREENER_DEFAULT_COMMAND)
})

test("custom still uses agentCommand / screenerCommand, including the stock Write bump", () => {
  assert.deepEqual(Model.providerTakeCommand("custom", null), Model.DEFAULT_AGENT_COMMAND)
  assert.deepEqual(Model.providerScreenerCommand("custom", null, null), Model.SCREENER_DEFAULT_COMMAND)
  assert.deepEqual(Model.providerTakeCommand("custom", ["codex", "exec"]), ["codex", "exec"])
  assert.deepEqual(Model.providerScreenerCommand("custom", ["codex", "exec"], null), ["codex", "exec"])
  assert.deepEqual(Model.providerScreenerCommand("custom", ["codex", "exec"], ["codex", "exec", "--sandbox", "workspace-write", "--search", "-"]),
    ["codex", "exec", "--sandbox", "workspace-write", "--search", "-"])
})

test("effectiveAgentProvider falls back only after a successful probe finds the saved id missing", () => {
  const installed = { claude: true, codex: false }
  assert.deepEqual(Model.effectiveAgentProvider("codex", installed, "pending"),
    { id: "codex", unavailable: false, requested: "" })
  assert.deepEqual(Model.effectiveAgentProvider("codex", installed, "missing"),
    { id: "codex", unavailable: false, requested: "" })
  assert.deepEqual(Model.effectiveAgentProvider("codex", installed, "ready"),
    { id: "claude", unavailable: true, requested: "codex" })
  assert.deepEqual(Model.effectiveAgentProvider("codex", { claude: false, codex: false }, "ready"),
    { id: "custom", unavailable: true, requested: "codex" })
  assert.deepEqual(Model.effectiveAgentProvider("claude", { claude: true, codex: true }, "ready"),
    { id: "claude", unavailable: false, requested: "" })
  assert.deepEqual(Model.effectiveAgentProvider("custom", { claude: false, codex: false }, "ready"),
    { id: "custom", unavailable: false, requested: "" })
  assert.match(Model.agentProviderNote(Model.effectiveAgentProvider("codex", installed, "ready")),
    /Codex is not installed.*Running Claude/)
  assert.equal(Model.agentProviderNote(Model.effectiveAgentProvider("claude", { claude: true }, "ready")), "")
})

test("agentProviderChips hide missing ids except the saved one; detector failure shows none", () => {
  assert.deepEqual(Model.agentProviderChips("claude", {}, "missing"), [])
  const pending = Model.agentProviderChips("claude", {}, "pending")
  assert.deepEqual(pending.map((c) => c.id), ["claude", "codex"])
  assert.ok(pending.every((c) => c.unavailable === false))
  const ready = Model.agentProviderChips("codex", { claude: true, codex: false }, "ready")
  assert.deepEqual(ready, [
    { id: "claude", label: "Claude", installed: true, unavailable: false },
    { id: "codex", label: "Codex", installed: false, unavailable: true }
  ])
  const onlyClaude = Model.agentProviderChips("claude", { claude: true, codex: false }, "ready")
  assert.deepEqual(onlyClaude.map((c) => c.id), ["claude"])
})

test("system default caption names supported ids and marks others unsupported", () => {
  assert.equal(Model.normalizeDefaultAgentId("pi\n"), "pi")
  assert.equal(Model.systemDefaultAgentCaption("pi"), "System default: pi (not supported in this plugin)")
  assert.equal(Model.systemDefaultAgentCaption("claude"), "System default: Claude")
  assert.equal(Model.systemDefaultAgentCaption(""), "")
  assert.equal(Model.agentProviderLabel("custom"), "Custom")
})
