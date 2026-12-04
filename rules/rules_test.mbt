// 规则引擎测试：组合规则、settings 排除、AS008 的 deny 覆盖。

///|
fn fact(
  component_id : String,
  capability : @model.Capability,
  evidence : String,
) -> @model.CapabilityFact {
  return {
    component_id,
    capability,
    confidence: @model.Inferred,
    evidence,
    source: "test",
  }
}

///|
fn component(id : String, kind : @model.ComponentKind) -> @model.Component {
  return { id, kind, name: id, source: "test", }
}

///|
fn has_rule(findings : Array[@model.Finding], rule_id : String) -> Bool {
  for finding in findings {
    if finding.rule_id == rule_id {
      return true
    }
  }
  false
}

///|
test "AS001 fires on secrets plus egress" {
  let facts = [
    fact("skill:x", @model.SecretsRead, "token"),
    fact("skill:x", @model.NetEgress, "http"),
  ]
  let findings = @rules.evaluate({
    components: [component("skill:x", @model.Skill)],
    facts,
    settings_allow: [],
    settings_deny: ["Bash", "Read(./.env)"],
    has_settings: true,
  })
  assert_true(has_rule(findings, "AS001"))
}

///|
test "settings component is excluded from combination rules" {
  let facts = [
    fact("settings", @model.FsRead, "allow Read"),
    fact("settings", @model.ShellExec, "allow Bash"),
  ]
  let findings = @rules.evaluate({
    components: [component("settings", @model.Settings)],
    facts,
    settings_allow: ["Read", "Bash"],
    settings_deny: [],
    has_settings: true,
  })
  assert_false(has_rule(findings, "AS002"))
  assert_true(has_rule(findings, "AS008"))
}

///|
test "AS008 is suppressed when deny covers shell and secrets" {
  let facts = [
    fact("tool:run", @model.ShellExec, "command"),
    fact("tool:key", @model.SecretsRead, "token"),
  ]
  let findings = @rules.evaluate({
    components: [
      component("tool:run", @model.Tool),
      component("tool:key", @model.Tool),
    ],
    facts,
    settings_allow: [],
    settings_deny: ["Bash", "Read(./.env)"],
    has_settings: true,
  })
  assert_false(has_rule(findings, "AS008"))
}

///|
test "AS003 fires on allow all" {
  let facts = [fact("settings", @model.Unknown("allow-all"), "allow *")]
  let findings = @rules.evaluate({
    components: [component("settings", @model.Settings)],
    facts,
    settings_allow: ["*"],
    settings_deny: [],
    has_settings: true,
  })
  assert_true(has_rule(findings, "AS003"))
}

///|
test "AS006 fires on secrets plus model call" {
  let facts = [
    fact("tool:x", @model.SecretsRead, "token"),
    fact("tool:x", @model.ModelCall, "llm"),
  ]
  let findings = @rules.evaluate({
    components: [component("tool:x", @model.Tool)],
    facts,
    settings_allow: [],
    settings_deny: ["Read(./.env)"],
    has_settings: true,
  })
  assert_true(has_rule(findings, "AS006"))
}

///|
test "AS009 fires on browser plus secrets" {
  let facts = [
    fact("tool:x", @model.BrowserControl, "navigate"),
    fact("tool:x", @model.SecretsRead, "token"),
  ]
  let findings = @rules.evaluate({
    components: [component("tool:x", @model.Tool)],
    facts,
    settings_allow: [],
    settings_deny: ["Read(./.env)"],
    has_settings: true,
  })
  assert_true(has_rule(findings, "AS009"))
}

///|
test "AS010 fires on clipboard plus egress" {
  let facts = [
    fact("tool:x", @model.Clipboard, "clipboard"),
    fact("tool:x", @model.NetEgress, "http"),
  ]
  let findings = @rules.evaluate({
    components: [component("tool:x", @model.Tool)],
    facts,
    settings_allow: [],
    settings_deny: [],
    has_settings: false,
  })
  assert_true(has_rule(findings, "AS010"))
}

///|
test "AS011 fires on opaque tool" {
  let facts = [
    fact("tool:x", @model.Unknown("no-capability-signal"), "no signal"),
  ]
  let findings = @rules.evaluate({
    components: [component("tool:x", @model.Tool)],
    facts,
    settings_allow: [],
    settings_deny: [],
    has_settings: false,
  })
  assert_true(has_rule(findings, "AS011"))
}
