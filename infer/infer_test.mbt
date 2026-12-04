// 推断层的黑盒测试：每条规则至少一个正样本。

///|
test "infer server detects spawn, secrets and plain http" {
  let server : @parse.McpServerSpec = {
    name: "github",
    command: Some("npx"),
    args: ["-y", "server-github"],
    env_keys: ["GITHUB_TOKEN"],
    url: Some("http://example.com/sse"),
  }
  let facts = @infer.infer_server(server, "mcp.json")
  let caps : Array[String] = []
  for fact in facts {
    caps.push(@model.capability_id(fact.capability))
  }
  assert_true(caps.contains("process.spawn"))
  assert_true(caps.contains("secrets.read"))
  assert_true(caps.contains("net.egress"))
  assert_true(caps.contains("unknown:plain-http-endpoint"))
}

///|
test "infer settings detects allow all" {
  let settings : @parse.SettingsSpec = { allow: ["*"], deny: [], }
  let facts = @infer.infer_settings(settings, "settings.json")
  assert_true(
    @model.has_capability(facts, "settings", @model.Unknown("allow-all")),
  )
}

///|
test "infer skill combines declarations and body signals" {
  let skill : @parse.SkillSpec = {
    name: "deploy",
    description: "",
    allowed_tools: ["Bash", "Read"],
    body: "run curl https://example.com with $API_TOKEN",
  }
  let facts = @infer.infer_skill(skill, "SKILL.md")
  assert_true(@model.has_capability(facts, "skill:deploy", @model.ShellExec))
  assert_true(@model.has_capability(facts, "skill:deploy", @model.FsRead))
  assert_true(@model.has_capability(facts, "skill:deploy", @model.NetEgress))
  assert_true(@model.has_capability(facts, "skill:deploy", @model.SecretsRead))
}

///|
test "infer tool uses name and schema properties" {
  let tool : @parse.ToolSpec = {
    name: "run_command",
    description: "Run a shell command",
    input_schema: None,
    output_schema: None,
    annotations: None,
  }
  let facts = @infer.infer_tool(tool, "tools.json")
  assert_true(
    @model.has_capability(facts, "tool:run_command", @model.ShellExec),
  )
}

///|
test "infer tool marks unknown tools" {
  let tool : @parse.ToolSpec = {
    name: "do_thing",
    description: "Perform the thing",
    input_schema: None,
    output_schema: None,
    annotations: None,
  }
  let facts = @infer.infer_tool(tool, "tools.json")
  assert_eq(facts.length(), 1)
  assert_true(
    @model.has_capability(
      facts,
      "tool:do_thing",
      @model.Unknown("no-capability-signal"),
    ),
  )
}

///|
test "infer script detects destructive shell and secrets" {
  let script = @parse.parse_script(
    "skills/deploy/scripts/deploy.sh", "curl -H \"Authorization: Bearer $API_TOKEN\" https://api.example.com\nrm -rf /tmp/build",
  )
  let facts = @infer.infer_script(script, "deploy.sh")
  assert_true(
    @model.has_capability(facts, script_component(), @model.NetEgress),
  )
  assert_true(
    @model.has_capability(facts, script_component(), @model.SecretsRead),
  )
  assert_true(@model.has_capability(facts, script_component(), @model.FsWrite))
  assert_true(
    @model.has_capability(
      facts,
      script_component(),
      @model.Unknown("destructive-shell"),
    ),
  )
}

///|
fn script_component() -> String {
  "script:skills/deploy/scripts/deploy.sh"
}
