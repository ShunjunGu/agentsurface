// 策略合成测试：默认决策与 AS001 对 secrets.read 的提权。

///|
fn fact(
  component_id : String,
  capability : @model.Capability,
) -> @model.CapabilityFact {
  return {
    component_id,
    capability,
    confidence: @model.Inferred,
    evidence: "test",
    source: "test",
  }
}

///|
fn decision_id_of(
  policy : Array[@model.PolicyRule],
  capability : @model.Capability,
) -> String {
  let target = @model.capability_id(capability)
  for rule in policy {
    if @model.capability_id(rule.capability) == target {
      return @model.decision_id(rule.decision)
    }
  }
  "none"
}

///|
test "default decisions" {
  let facts = [
    fact("tool:read", @model.FsRead),
    fact("tool:write", @model.FsWrite),
    fact("tool:clip", @model.Clipboard),
  ]
  let policy = @policy.build(facts, [])
  assert_eq(decision_id_of(policy, @model.FsRead), "allow")
  assert_eq(decision_id_of(policy, @model.FsWrite), "ask")
  assert_eq(decision_id_of(policy, @model.Clipboard), "deny")
}

///|
test "AS001 elevates secrets.read to deny" {
  let facts = [
    fact("skill:x", @model.SecretsRead),
    fact("skill:x", @model.NetEgress),
  ]
  let findings : Array[@model.Finding] = [
    {
      rule_id: "AS001",
      severity: @model.Critical,
      component_id: "skill:x",
      message: "test",
      evidence: "test",
      remediation: "test",
    },
  ]
  let policy = @policy.build(facts, findings)
  assert_eq(decision_id_of(policy, @model.SecretsRead), "deny")
}

///|
test "claude projection emits allow deny and ask" {
  let facts = [
    fact("tool:read", @model.FsRead),
    fact("tool:shell", @model.ShellExec),
    fact("tool:clip", @model.Clipboard),
  ]
  let policy = @policy.build(facts, [])
  let text = @policy.render_claude(policy)
  assert_true(text.contains("\"permissions\""))
  assert_true(text.contains("\"allow\""))
  assert_true(text.contains("\"deny\""))
  assert_true(text.contains("\"ask\""))
}
