// 端到端测试：直接扫描 3 个 fixture。
// 依赖仓库根目录下的 fixtures/，moon test 的工作目录是模块根。

///|
fn rule_ids(report : @model.Report) -> Map[String, Bool] {
  let ids : Map[String, Bool] = Map([])
  for finding in report.findings {
    ids.set(finding.rule_id, true)
  }
  ids
}

///|
fn has(ids : Map[String, Bool], rule_id : String) -> Bool {
  match ids.get(rule_id) {
    Some(_) => true
    None => false
  }
}

///|
test "risky fixture finds the expected critical rules" {
  let report = @agentsurface.analyze_project("fixtures/risky-agent")
  let ids = rule_ids(report)
  assert_true(has(ids, "AS001"))
  assert_true(has(ids, "AS002"))
  assert_true(has(ids, "AS003"))
  assert_true(has(ids, "AS004"))
  assert_true(has(ids, "AS005"))
  assert_true(has(ids, "AS008"))
  assert_true(report.components.length() >= 8)
}

///|
test "benign fixture has no findings" {
  let report = @agentsurface.analyze_project("fixtures/benign-agent")
  assert_eq(report.findings.length(), 0)
  assert_true(report.facts.length() > 0)
}

///|
test "mixed fixture has only the opaque tool finding" {
  let report = @agentsurface.analyze_project("fixtures/mixed-agent")
  let ids = rule_ids(report)
  assert_true(has(ids, "AS011"))
  assert_false(has(ids, "AS001"))
  assert_false(has(ids, "AS002"))
}
