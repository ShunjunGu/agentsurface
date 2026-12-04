// 项目级风险规则。
// 与 mcpscan 的「单快照」规则不同，这里同时看组件的能力组合与宿主权限：
// 同一组件同时具备两类能力，才构成可利用路径。

///|
pub(all) struct RuleInfo {
  id : String
  name : String
  severity : @model.Severity
  description : String
  remediation : String
}

///|
pub(all) struct RuleInput {
  components : Array[@model.Component]
  facts : Array[@model.CapabilityFact]
  settings_allow : Array[String]
  settings_deny : Array[String]
  has_settings : Bool
}

///|
pub fn rule_infos() -> Array[RuleInfo] {
  [
    {
      id: "AS001",
      name: "credential-exfiltration-path",
      severity: @model.Critical,
      description: "同一组件同时具备凭据读取与网络出站能力，可把密钥直接发往外部。",
      remediation: "拆分为两个组件；或拒绝 secrets.read，改用短期令牌与代理注入。",
    },
    {
      id: "AS002",
      name: "read-and-exec",
      severity: @model.High,
      description: "同一组件同时具备文件读取与命令执行能力，可读取任意文件并执行任意代码。",
      remediation: "限制命令白名单；或把文件读取与命令执行拆到不同组件。",
    },
    {
      id: "AS003",
      name: "allow-all-permissions",
      severity: @model.High,
      description: "宿主权限设置放行了全部工具，最小权限形同虚设。",
      remediation: "删除 `*` / `all`，改为按工具名的显式 allowlist。",
    },
    {
      id: "AS004",
      name: "plain-http-endpoint",
      severity: @model.Medium,
      description: "远程 MCP 端点使用明文 HTTP，传输内容可被窃听或篡改。",
      remediation: "改用 HTTPS；或在可信内网中显式记录该例外。",
    },
    {
      id: "AS005",
      name: "destructive-shell",
      severity: @model.High,
      description: "技能脚本包含破坏性命令（如 `rm -rf`、`chmod 777`）。",
      remediation: "把破坏性操作移出技能；或改为受控脚本并加白名单。",
    },
    {
      id: "AS006",
      name: "secrets-to-model",
      severity: @model.Medium,
      description: "同一组件同时具备凭据读取与模型调用能力，凭据可能进入模型上下文。",
      remediation: "在送入模型前脱敏；或拆分凭据读取与模型调用。",
    },
    {
      id: "AS007",
      name: "write-and-egress",
      severity: @model.Medium,
      description: "同一组件同时具备文件写入与网络出站能力，存在数据外传或篡改风险。",
      remediation: "限制写入目录；或把写入与出站拆到不同组件。",
    },
    {
      id: "AS008",
      name: "missing-deny-policy",
      severity: @model.Medium,
      description: "项目存在高风险能力，但宿主权限设置没有对应的 deny 规则。",
      remediation: "为 shell.exec / secrets.read 增加显式 deny，或在策略中改为 ask。",
    },
    {
      id: "AS009",
      name: "browser-and-secrets",
      severity: @model.Medium,
      description: "同一组件同时具备浏览器控制与凭据读取能力，可自动抓取已登录会话。",
      remediation: "使用隔离的浏览器配置；或拒绝 secrets.read。",
    },
    {
      id: "AS010",
      name: "clipboard-and-egress",
      severity: @model.Low,
      description: "同一组件同时具备剪贴板与网络出站能力，剪贴板内容可被外传。",
      remediation: "拒绝 clipboard；或把出站限制到固定域名。",
    },
    {
      id: "AS011",
      name: "opaque-tool",
      severity: @model.Low,
      description: "工具的名称、描述与 schema 都没有可判定能力的信号，需要人工审阅。",
      remediation: "补充清晰的工具描述与参数 schema；或把该工具加入人工白名单。",
    },
    {
      id: "AS012",
      name: "spawn-and-secrets",
      severity: @model.Medium,
      description: "同一组件同时具备进程派生与凭据读取能力，子进程可继承环境中的密钥。",
      remediation: "在派生进程前清理环境变量；或拆分进程派生与凭据读取。",
    },
  ]
}

///|
fn make_finding(
  rule_id : String,
  severity : @model.Severity,
  component_id : String,
  message : String,
  evidence : String,
  remediation : String,
) -> @model.Finding {
  return { rule_id, severity, component_id, message, evidence, remediation, }
}

///|
fn capability_set(
  facts : Array[@model.CapabilityFact],
  component_id : String,
) -> Map[String, Bool] {
  let set : Map[String, Bool] = Map([])
  for fact in facts {
    if fact.component_id == component_id {
      set.set(@model.capability_id(fact.capability), true)
    }
  }
  set
}

///|
fn set_has(set : Map[String, Bool], key : String) -> Bool {
  match set.get(key) {
    Some(_) => true
    None => false
  }
}

///|
fn evidence_for(
  facts : Array[@model.CapabilityFact],
  component_id : String,
  caps : Array[String],
) -> String {
  let buffer = StringBuilder()
  let mut first = true
  for fact in facts {
    if fact.component_id != component_id {
      continue
    }
    if caps.contains(@model.capability_id(fact.capability)) {
      if !first {
        buffer.write_string("；")
      }
      first = false
      buffer.write_string(fact.evidence)
    }
  }
  buffer.to_string()
}

///|
fn push_unique(
  findings : Array[@model.Finding],
  seen : Map[String, Bool],
  finding : @model.Finding,
) -> Unit {
  let key = finding.rule_id + "|" + finding.component_id
  match seen.get(key) {
    Some(_) => ()
    None => {
      seen.set(key, true)
      findings.push(finding)
    }
  }
}

///|
fn deny_covers(patterns : Array[String], cap_id : String) -> Bool {
  let needles = match cap_id {
    "shell.exec" => ["bash", "shell", "exec"]
    "secrets.read" => [".env", "secret", "token", "credential", "read(./"]
    "fs.write" => ["write", "edit"]
    "net.egress" => ["web", "fetch", "http"]
    "process.spawn" => ["task", "spawn"]
    "browser.control" => ["browser"]
    "db.query" => ["sql", "db", "database"]
    "clipboard" => ["clipboard"]
    _ => []
  }
  for pattern in patterns {
    let lowered = pattern.to_lower()
    for needle in needles {
      if lowered.contains(needle) {
        return true
      }
    }
  }
  false
}

///|
fn join_patterns(patterns : Array[String]) -> String {
  let buffer = StringBuilder()
  let mut first = true
  for pattern in patterns {
    if !first {
      buffer.write_string(", ")
    }
    first = false
    buffer.write_string(pattern)
  }
  buffer.to_string()
}

///|
fn is_settings_component(component : @model.Component) -> Bool {
  match component.kind {
    @model.Settings => true
    _ => false
  }
}

///|
pub fn evaluate(input : RuleInput) -> Array[@model.Finding] {
  let findings : Array[@model.Finding] = []
  let seen : Map[String, Bool] = Map([])
  for component in input.components {
    let cid = component.id
    let set = capability_set(input.facts, cid)
    // settings 是权限声明，不是执行组件；组合规则只看实际执行体，
    // 权限层面的问题由 AS003 / AS008 负责。
    let settings_component = is_settings_component(component)

    if !settings_component &&
      set_has(set, "secrets.read") &&
      set_has(set, "net.egress") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS001",
          @model.Critical,
          cid,
          "凭据读取与网络出站同时存在，可把密钥直接发往外部。",
          evidence_for(input.facts, cid, ["secrets.read", "net.egress"]),
          "拆分为两个组件；或拒绝 secrets.read，改用短期令牌与代理注入。",
        ),
      )
    }
    if !settings_component &&
      set_has(set, "fs.read") &&
      set_has(set, "shell.exec") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS002",
          @model.High,
          cid,
          "文件读取与命令执行同时存在，可读取任意文件并执行任意代码。",
          evidence_for(input.facts, cid, ["fs.read", "shell.exec"]),
          "限制命令白名单；或把文件读取与命令执行拆到不同组件。",
        ),
      )
    }
    if !settings_component &&
      set_has(set, "secrets.read") &&
      set_has(set, "model.call") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS006",
          @model.Medium,
          cid,
          "凭据读取与模型调用同时存在，凭据可能进入模型上下文。",
          evidence_for(input.facts, cid, ["secrets.read", "model.call"]),
          "在送入模型前脱敏；或拆分凭据读取与模型调用。",
        ),
      )
    }
    if !settings_component &&
      set_has(set, "fs.write") &&
      set_has(set, "net.egress") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS007",
          @model.Medium,
          cid,
          "文件写入与网络出站同时存在，存在数据外传或篡改风险。",
          evidence_for(input.facts, cid, ["fs.write", "net.egress"]),
          "限制写入目录；或把写入与出站拆到不同组件。",
        ),
      )
    }
    if !settings_component &&
      set_has(set, "browser.control") &&
      set_has(set, "secrets.read") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS009",
          @model.Medium,
          cid,
          "浏览器控制与凭据读取同时存在，可自动抓取已登录会话。",
          evidence_for(input.facts, cid, ["browser.control", "secrets.read"]),
          "使用隔离的浏览器配置；或拒绝 secrets.read。",
        ),
      )
    }
    if !settings_component &&
      set_has(set, "clipboard") &&
      set_has(set, "net.egress") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS010",
          @model.Low,
          cid,
          "剪贴板与网络出站同时存在，剪贴板内容可被外传。",
          evidence_for(input.facts, cid, ["clipboard", "net.egress"]),
          "拒绝 clipboard；或把出站限制到固定域名。",
        ),
      )
    }
    if !settings_component &&
      set_has(set, "process.spawn") &&
      set_has(set, "secrets.read") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS012",
          @model.Medium,
          cid,
          "进程派生与凭据读取同时存在，子进程可继承环境中的密钥。",
          evidence_for(input.facts, cid, ["process.spawn", "secrets.read"]),
          "在派生进程前清理环境变量；或拆分进程派生与凭据读取。",
        ),
      )
    }
    if set_has(set, "unknown:allow-all") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS003",
          @model.High,
          cid,
          "宿主权限设置放行了全部工具，最小权限形同虚设。",
          evidence_for(input.facts, cid, ["unknown:allow-all"]),
          "删除 `*` / `all`，改为按工具名的显式 allowlist。",
        ),
      )
    }
    if set_has(set, "unknown:plain-http-endpoint") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS004",
          @model.Medium,
          cid,
          "远程 MCP 端点使用明文 HTTP，传输内容可被窃听或篡改。",
          evidence_for(input.facts, cid, ["unknown:plain-http-endpoint"]),
          "改用 HTTPS；或在可信内网中显式记录该例外。",
        ),
      )
    }
    if set_has(set, "unknown:destructive-shell") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS005",
          @model.High,
          cid,
          "技能脚本包含破坏性命令（如 `rm -rf`、`chmod 777`）。",
          evidence_for(input.facts, cid, ["unknown:destructive-shell"]),
          "把破坏性操作移出技能；或改为受控脚本并加白名单。",
        ),
      )
    }
    if set_has(set, "unknown:no-capability-signal") {
      push_unique(
        findings,
        seen,
        make_finding(
          "AS011",
          @model.Low,
          cid,
          "工具的名称、描述与 schema 都没有可判定能力的信号，需要人工审阅。",
          evidence_for(input.facts, cid, ["unknown:no-capability-signal"]),
          "补充清晰的工具描述与参数 schema；或把该工具加入人工白名单。",
        ),
      )
    }
  }

  // AS008：高风险能力必须被 deny 显式覆盖。
  let uncovered : Array[String] = []
  let mut has_shell = false
  let mut has_secrets = false
  for fact in input.facts {
    match fact.capability {
      @model.ShellExec => has_shell = true
      @model.SecretsRead => has_secrets = true
      _ => ()
    }
  }
  if has_shell && !deny_covers(input.settings_deny, "shell.exec") {
    uncovered.push("shell.exec")
  }
  if has_secrets && !deny_covers(input.settings_deny, "secrets.read") {
    uncovered.push("secrets.read")
  }
  if uncovered.length() > 0 {
    let evidence = if input.has_settings {
      "现有 deny: [" + join_patterns(input.settings_deny) + "]"
    } else {
      "未发现宿主权限设置"
    }
    push_unique(
      findings,
      seen,
      make_finding(
        "AS008",
        @model.Medium,
        "settings",
        "高风险能力没有被 deny 显式覆盖: " +
        join_patterns(uncovered),
        evidence,
        "为 shell.exec / secrets.read 增加显式 deny，或在策略中改为 ask。",
      ),
    )
  }
  findings
}
