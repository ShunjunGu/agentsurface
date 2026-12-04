// 报告渲染：文本 / JSON / SARIF 2.1.0 / Markdown。
// 所有渲染器都只读 Report，不做新的判断。

///|
pub fn version() -> String {
  "0.1.0"
}

///|
fn count_by_severity(
  findings : Array[@model.Finding],
  severity : @model.Severity,
) -> Int32 {
  let mut count = 0
  for finding in findings {
    if @model.severity_rank(finding.severity) == @model.severity_rank(severity) {
      count += 1
    }
  }
  count
}

///|
fn component_source(report : @model.Report, component_id : String) -> String {
  for component in report.components {
    if component.id == component_id {
      return component.source
    }
  }
  report.project_root
}

///|
fn md_cell(text : String) -> String {
  text.replace_all(old="|", new="\\|").replace_all(old="\n", new=" ")
}

///|
pub fn render_text(report : @model.Report) -> String {
  let b = StringBuilder()
  b.write_string("agentsurface ")
  b.write_string(version())
  b.write_string(" — Agent capability report\n")
  b.write_string("project: ")
  b.write_string(report.project_root)
  b.write_string("\n")
  b.write_string("components: ")
  b.write_string(report.components.length().to_string())
  b.write_string("  facts: ")
  b.write_string(report.facts.length().to_string())
  b.write_string("  findings: ")
  b.write_string(report.findings.length().to_string())
  b.write_string("\n")
  b.write_string("severity: critical=")
  b.write_string(
    count_by_severity(report.findings, @model.Critical).to_string(),
  )
  b.write_string(" high=")
  b.write_string(count_by_severity(report.findings, @model.High).to_string())
  b.write_string(" medium=")
  b.write_string(count_by_severity(report.findings, @model.Medium).to_string())
  b.write_string(" low=")
  b.write_string(count_by_severity(report.findings, @model.Low).to_string())
  b.write_string(" info=")
  b.write_string(count_by_severity(report.findings, @model.Info).to_string())
  b.write_string("\n\ncomponents:\n")
  for component in report.components {
    b.write_string("  ")
    b.write_string(component.id)
    b.write_string("  (")
    b.write_string(@model.component_kind_id(component.kind))
    b.write_string(")  ")
    b.write_string(component.source)
    b.write_string("\n")
  }
  b.write_string("\ncapability facts:\n")
  for fact in report.facts {
    b.write_string("  ")
    b.write_string(fact.component_id)
    b.write_string("  ")
    b.write_string(@model.capability_id(fact.capability))
    b.write_string("  [")
    b.write_string(@model.confidence_id(fact.confidence))
    b.write_string("]  ")
    b.write_string(fact.evidence)
    b.write_string("\n")
  }
  b.write_string("\nfindings:\n")
  let mut index = 1
  for finding in report.findings {
    b.write_string("  ")
    b.write_string(index.to_string())
    b.write_string(". ")
    b.write_string(finding.rule_id)
    b.write_string(" [")
    b.write_string(@model.severity_id(finding.severity))
    b.write_string("] ")
    b.write_string(finding.component_id)
    b.write_string("\n     ")
    b.write_string(finding.message)
    b.write_string("\n     evidence: ")
    b.write_string(finding.evidence)
    b.write_string("\n     fix: ")
    b.write_string(finding.remediation)
    b.write_string("\n")
    index += 1
  }
  b.write_string("\npolicy:\n")
  for rule in report.policy {
    b.write_string("  ")
    b.write_string(@model.decision_id(rule.decision))
    b.write_string("  ")
    b.write_string(@model.capability_id(rule.capability))
    b.write_string("  — ")
    b.write_string(rule.reason)
    b.write_string("\n")
  }
  b.write_string("\nunknowns:\n")
  if report.unknowns.length() == 0 {
    b.write_string("  (none)\n")
  } else {
    for unknown in report.unknowns {
      b.write_string("  - ")
      b.write_string(unknown)
      b.write_string("\n")
    }
  }
  b.to_string()
}

///|
fn json_components(report : @model.Report) -> Array[Json] {
  let items : Array[Json] = []
  for component in report.components {
    items.push(
      Json::object(
        Map([
          ("id", Json::string(component.id)),
          ("kind", Json::string(@model.component_kind_id(component.kind))),
          ("name", Json::string(component.name)),
          ("source", Json::string(component.source)),
        ]),
      ),
    )
  }
  items
}

///|
fn json_facts(report : @model.Report) -> Array[Json] {
  let items : Array[Json] = []
  for fact in report.facts {
    items.push(
      Json::object(
        Map([
          ("component_id", Json::string(fact.component_id)),
          ("capability", Json::string(@model.capability_id(fact.capability))),
          ("confidence", Json::string(@model.confidence_id(fact.confidence))),
          ("evidence", Json::string(fact.evidence)),
          ("source", Json::string(fact.source)),
        ]),
      ),
    )
  }
  items
}

///|
fn json_findings(report : @model.Report) -> Array[Json] {
  let items : Array[Json] = []
  for finding in report.findings {
    items.push(
      Json::object(
        Map([
          ("rule_id", Json::string(finding.rule_id)),
          ("severity", Json::string(@model.severity_id(finding.severity))),
          ("component_id", Json::string(finding.component_id)),
          ("message", Json::string(finding.message)),
          ("evidence", Json::string(finding.evidence)),
          ("remediation", Json::string(finding.remediation)),
        ]),
      ),
    )
  }
  items
}

///|
fn json_policy(report : @model.Report) -> Array[Json] {
  let items : Array[Json] = []
  for rule in report.policy {
    items.push(
      Json::object(
        Map([
          ("capability", Json::string(@model.capability_id(rule.capability))),
          ("decision", Json::string(@model.decision_id(rule.decision))),
          ("reason", Json::string(rule.reason)),
        ]),
      ),
    )
  }
  items
}

///|
pub fn render_json(report : @model.Report) -> String {
  let summary = Json::object(
    Map([
      ("components", Json::number(report.components.length().to_double())),
      ("facts", Json::number(report.facts.length().to_double())),
      ("findings", Json::number(report.findings.length().to_double())),
      (
        "severity",
        Json::object(
          Map([
            (
              "critical",
              Json::number(
                count_by_severity(report.findings, @model.Critical).to_double(),
              ),
            ),
            (
              "high",
              Json::number(
                count_by_severity(report.findings, @model.High).to_double(),
              ),
            ),
            (
              "medium",
              Json::number(
                count_by_severity(report.findings, @model.Medium).to_double(),
              ),
            ),
            (
              "low",
              Json::number(
                count_by_severity(report.findings, @model.Low).to_double(),
              ),
            ),
            (
              "info",
              Json::number(
                count_by_severity(report.findings, @model.Info).to_double(),
              ),
            ),
          ]),
        ),
      ),
    ]),
  )
  let unknowns : Array[Json] = []
  for unknown in report.unknowns {
    unknowns.push(Json::string(unknown))
  }
  let root = Json::object(
    Map([
      ("schema", Json::string("agentsurface.report.v1")),
      ("generated_by", Json::string("agentsurface")),
      ("version", Json::string(version())),
      ("project_root", Json::string(report.project_root)),
      ("summary", summary),
      ("components", Json::array(json_components(report))),
      ("facts", Json::array(json_facts(report))),
      ("findings", Json::array(json_findings(report))),
      ("policy", Json::array(json_policy(report))),
      ("unknowns", Json::array(unknowns)),
    ]),
  )
  root.stringify(indent=2)
}

///|
fn sarif_level(severity : @model.Severity) -> String {
  match severity {
    @model.Critical | @model.High => "error"
    @model.Medium => "warning"
    _ => "note"
  }
}

///|
pub fn render_sarif(report : @model.Report) -> String {
  let rule_items : Array[Json] = []
  for info in @rules.rule_infos() {
    rule_items.push(
      Json::object(
        Map([
          ("id", Json::string(info.id)),
          ("name", Json::string(info.name)),
          (
            "shortDescription",
            Json::object(Map([("text", Json::string(info.description))])),
          ),
          (
            "defaultConfiguration",
            Json::object(
              Map([("level", Json::string(sarif_level(info.severity)))]),
            ),
          ),
          (
            "help",
            Json::object(Map([("text", Json::string(info.remediation))])),
          ),
        ]),
      ),
    )
  }
  let result_items : Array[Json] = []
  for finding in report.findings {
    let source = component_source(report, finding.component_id)
    result_items.push(
      Json::object(
        Map([
          ("ruleId", Json::string(finding.rule_id)),
          ("level", Json::string(sarif_level(finding.severity))),
          (
            "message",
            Json::object(
              Map([
                (
                  "text",
                  Json::string(
                    finding.message + " (" + finding.component_id + ")",
                  ),
                ),
              ]),
            ),
          ),
          (
            "locations",
            Json::array([
              Json::object(
                Map([
                  (
                    "physicalLocation",
                    Json::object(
                      Map([
                        (
                          "artifactLocation",
                          Json::object(Map([("uri", Json::string(source))])),
                        ),
                        (
                          "region",
                          Json::object(
                            Map([
                              ("startLine", Json::number(1.0)),
                              ("startColumn", Json::number(1.0)),
                            ]),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
          (
            "properties",
            Json::object(
              Map([
                ("component_id", Json::string(finding.component_id)),
                ("evidence", Json::string(finding.evidence)),
                ("remediation", Json::string(finding.remediation)),
              ]),
            ),
          ),
        ]),
      ),
    )
  }
  let driver = Json::object(
    Map([
      ("name", Json::string("agentsurface")),
      ("version", Json::string(version())),
      (
        "informationUri",
        Json::string("https://github.com/ShunjunGu/agentsurface"),
      ),
      ("rules", Json::array(rule_items)),
    ]),
  )
  let run = Json::object(
    Map([
      ("tool", Json::object(Map([("driver", driver)]))),
      ("results", Json::array(result_items)),
    ]),
  )
  let root = Json::object(
    Map([
      ("$schema", Json::string("https://json.schemastore.org/sarif-2.1.0.json")),
      ("version", Json::string("2.1.0")),
      ("runs", Json::array([run])),
    ]),
  )
  root.stringify(indent=2)
}

///|
pub fn render_markdown(report : @model.Report) -> String {
  let b = StringBuilder()
  b.write_string("# Agent capability report\n\n")
  b.write_string("- Project: `")
  b.write_string(report.project_root)
  b.write_string("`\n- Generated by: agentsurface ")
  b.write_string(version())
  b.write_string("\n\n## Summary\n\n")
  b.write_string(
    "| components | facts | findings | critical | high | medium | low | info |\n",
  )
  b.write_string("| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |\n")
  b.write_string("| ")
  b.write_string(report.components.length().to_string())
  b.write_string(" | ")
  b.write_string(report.facts.length().to_string())
  b.write_string(" | ")
  b.write_string(report.findings.length().to_string())
  b.write_string(" | ")
  b.write_string(
    count_by_severity(report.findings, @model.Critical).to_string(),
  )
  b.write_string(" | ")
  b.write_string(count_by_severity(report.findings, @model.High).to_string())
  b.write_string(" | ")
  b.write_string(count_by_severity(report.findings, @model.Medium).to_string())
  b.write_string(" | ")
  b.write_string(count_by_severity(report.findings, @model.Low).to_string())
  b.write_string(" | ")
  b.write_string(count_by_severity(report.findings, @model.Info).to_string())
  b.write_string(" |\n\n## Capability graph\n\n```mermaid\n")
  b.write_string(@graph.render_mermaid(@graph.build(report)))
  b.write_string(
    "```\n\n## Components\n\n| id | kind | source |\n| --- | --- | --- |\n",
  )
  for component in report.components {
    b.write_string("| `")
    b.write_string(md_cell(component.id))
    b.write_string("` | ")
    b.write_string(@model.component_kind_id(component.kind))
    b.write_string(" | `")
    b.write_string(md_cell(component.source))
    b.write_string("` |\n")
  }
  b.write_string(
    "\n## Capability facts\n\n| component | capability | confidence | evidence |\n| --- | --- | --- | --- |\n",
  )
  for fact in report.facts {
    b.write_string("| `")
    b.write_string(md_cell(fact.component_id))
    b.write_string("` | `")
    b.write_string(@model.capability_id(fact.capability))
    b.write_string("` | ")
    b.write_string(@model.confidence_id(fact.confidence))
    b.write_string(" | ")
    b.write_string(md_cell(fact.evidence))
    b.write_string(" |\n")
  }
  b.write_string(
    "\n## Findings\n\n| rule | severity | component | message | remediation |\n| --- | --- | --- | --- | --- |\n",
  )
  for finding in report.findings {
    b.write_string("| ")
    b.write_string(finding.rule_id)
    b.write_string(" | ")
    b.write_string(@model.severity_id(finding.severity))
    b.write_string(" | `")
    b.write_string(md_cell(finding.component_id))
    b.write_string("` | ")
    b.write_string(md_cell(finding.message))
    b.write_string(" | ")
    b.write_string(md_cell(finding.remediation))
    b.write_string(" |\n")
  }
  b.write_string(
    "\n## Least-privilege policy\n\n| capability | decision | reason |\n| --- | --- | --- |\n",
  )
  for rule in report.policy {
    b.write_string("| `")
    b.write_string(@model.capability_id(rule.capability))
    b.write_string("` | ")
    b.write_string(@model.decision_id(rule.decision))
    b.write_string(" | ")
    b.write_string(md_cell(rule.reason))
    b.write_string(" |\n")
  }
  b.write_string("\n## Unknowns\n\n")
  if report.unknowns.length() == 0 {
    b.write_string("- (none)\n")
  } else {
    for unknown in report.unknowns {
      b.write_string("- ")
      b.write_string(unknown)
      b.write_string("\n")
    }
  }
  b.to_string()
}
