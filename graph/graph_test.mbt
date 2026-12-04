// 图谱测试：节点、边与 Mermaid id 清洗。

///|
fn sample_report() -> @model.Report {
  let component : @model.Component = {
    id: "skill:deploy",
    kind: @model.Skill,
    name: "deploy",
    source: "SKILL.md",
  }
  let fact : @model.CapabilityFact = {
    component_id: "skill:deploy",
    capability: @model.ShellExec,
    confidence: @model.Explicit,
    evidence: "Bash",
    source: "SKILL.md",
  }
  return {
    project_root: "fixture",
    components: [component],
    facts: [fact],
    findings: [],
    policy: [],
    unknowns: [],
  }
}

///|
test "graph has component and capability nodes" {
  let graph = @graph.build(sample_report())
  assert_eq(graph.nodes.length(), 2)
  assert_eq(graph.edges.length(), 1)
  assert_eq(graph.edges[0].label, "explicit")
}

///|
test "mermaid ids are sanitized" {
  let text = @graph.render_mermaid(@graph.build(sample_report()))
  assert_true(text.contains("c_skill_deploy"))
  assert_true(text.contains("cap_shell_exec"))
  assert_true(text.contains("-->|explicit|"))
}
