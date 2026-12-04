// 报告渲染测试：字段存在性与 SARIF 版本。

///|
fn sample_report() -> @model.Report {
  let component : @model.Component = {
    id: "skill:deploy",
    kind: @model.Skill,
    name: "deploy",
    source: "skills/deploy/SKILL.md",
  }
  let fact : @model.CapabilityFact = {
    component_id: "skill:deploy",
    capability: @model.ShellExec,
    confidence: @model.Explicit,
    evidence: "allowed-tools 声明了命令执行: Bash",
    source: "skills/deploy/SKILL.md",
  }
  let finding : @model.Finding = {
    rule_id: "AS002",
    severity: @model.High,
    component_id: "skill:deploy",
    message: "文件读取与命令执行同时存在",
    evidence: "test",
    remediation: "限制命令白名单",
  }
  let policy : @model.PolicyRule = {
    capability: @model.ShellExec,
    decision: @model.Ask,
    reason: "命令执行需要审批",
  }
  return {
    project_root: "fixture",
    components: [component],
    facts: [fact],
    findings: [finding],
    policy: [policy],
    unknowns: ["未发现宿主权限设置"],
  }
}

///|
test "json report has schema and counts" {
  let text = @report.render_json(sample_report())
  assert_true(text.contains("\"schema\": \"agentsurface.report.v1\""))
  assert_true(text.contains("\"findings\": 1"))
  assert_true(text.contains("\"rule_id\": \"AS002\""))
}

///|
test "sarif report is 2.1.0 with rule metadata" {
  let text = @report.render_sarif(sample_report())
  assert_true(text.contains("\"version\": \"2.1.0\""))
  assert_true(text.contains("\"name\": \"agentsurface\""))
  assert_true(text.contains("\"ruleId\": \"AS002\""))
}

///|
test "markdown report contains mermaid and tables" {
  let text = @report.render_markdown(sample_report())
  assert_true(text.contains("```mermaid"))
  assert_true(text.contains("## Findings"))
  assert_true(text.contains("## Least-privilege policy"))
}

///|
test "text report contains findings and policy" {
  let text = @report.render_text(sample_report())
  assert_true(text.contains("AS002"))
  assert_true(text.contains("skill:deploy"))
  assert_true(text.contains("ask"))
}
