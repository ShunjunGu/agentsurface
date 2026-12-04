// 最小权限策略合成。
// 策略是能力级的：同一能力在项目里只要出现过，就给出一个 allow / ask /
// deny 决策与理由。组合风险（AS001）会把凭据读取提升为 deny。

///|
fn collect_capabilities(
  facts : Array[@model.CapabilityFact],
) -> Array[@model.Capability] {
  let result : Array[@model.Capability] = []
  let seen : Map[String, Bool] = Map([])
  for fact in facts {
    let id = @model.capability_id(fact.capability)
    match seen.get(id) {
      Some(_) => ()
      None => {
        seen.set(id, true)
        result.push(fact.capability)
      }
    }
  }
  result
}

///|
fn count_capability(
  facts : Array[@model.CapabilityFact],
  capability : @model.Capability,
) -> Int32 {
  let target = @model.capability_id(capability)
  let mut count = 0
  for fact in facts {
    if @model.capability_id(fact.capability) == target {
      count += 1
    }
  }
  count
}

///|
fn has_finding(findings : Array[@model.Finding], rule_id : String) -> Bool {
  for finding in findings {
    if finding.rule_id == rule_id {
      return true
    }
  }
  false
}

///|
fn decide(
  capability : @model.Capability,
  secret_egress : Bool,
) -> (@model.Decision, String) {
  match capability {
    @model.FsRead => (@model.Allow, "只读访问，默认放行")
    @model.ModelCall => (@model.Allow, "模型调用，默认放行")
    @model.FsWrite => (@model.Ask, "写入文件需要审批")
    @model.NetEgress => (@model.Ask, "网络出站需要审批")
    @model.ShellExec => (@model.Ask, "命令执行需要审批")
    @model.DbQuery => (@model.Ask, "数据库访问需要审批")
    @model.BrowserControl => (@model.Ask, "浏览器控制需要审批")
    @model.ProcessSpawn => (@model.Ask, "进程派生需要审批")
    @model.SecretsRead =>
      if secret_egress {
        (@model.Deny, "存在凭据外传组合（AS001），默认拒绝")
      } else {
        (@model.Ask, "凭据读取需要审批")
      }
    @model.Clipboard => (@model.Deny, "剪贴板读取默认拒绝")
    @model.Unknown(raw) =>
      (@model.Ask, "无法判定（" + raw + "），需人工审阅")
  }
}

///|
pub fn build(
  facts : Array[@model.CapabilityFact],
  findings : Array[@model.Finding],
) -> Array[@model.PolicyRule] {
  let policy : Array[@model.PolicyRule] = []
  let secret_egress = has_finding(findings, "AS001")
  for capability in collect_capabilities(facts) {
    let (decision, base_reason) = decide(capability, secret_egress)
    let count = count_capability(facts, capability)
    policy.push({
      capability,
      decision,
      reason: base_reason +
      "；涉及 " +
      count.to_string() +
      " 条能力事实",
    })
  }
  policy
}

///|
pub fn render_json(policy : Array[@model.PolicyRule]) -> String {
  let rules : Array[Json] = []
  for rule in policy {
    rules.push(
      Json::object(
        Map([
          ("capability", Json::string(@model.capability_id(rule.capability))),
          ("decision", Json::string(@model.decision_id(rule.decision))),
          ("reason", Json::string(rule.reason)),
        ]),
      ),
    )
  }
  let root = Json::object(
    Map([
      ("schema", Json::string("agentsurface.policy.v1")),
      ("generated_by", Json::string("agentsurface")),
      ("rules", Json::array(rules)),
    ]),
  )
  root.stringify(indent=2)
}

///|
fn claude_tools(capability : @model.Capability) -> Array[String] {
  match capability {
    @model.FsRead => ["Read"]
    @model.FsWrite => ["Edit", "Write"]
    @model.ShellExec => ["Bash"]
    @model.NetEgress => ["WebFetch", "WebSearch"]
    @model.ProcessSpawn => ["Task"]
    @model.BrowserControl => ["mcp__browser"]
    @model.SecretsRead => ["Read(./.env)", "Read(./.env.*)"]
    @model.DbQuery => ["mcp__database"]
    @model.Clipboard => ["mcp__clipboard"]
    @model.ModelCall => []
    @model.Unknown(_) => []
  }
}

///|
fn push_once(target : Array[String], value : String) -> Unit {
  if !target.contains(value) {
    target.push(value)
  }
}

///|
/// Claude 权限投影：只输出 allow / deny；ask 放在 x-agentsurface 扩展字段，
/// 因为 Claude settings 本身没有 ask 语义。
pub fn render_claude(policy : Array[@model.PolicyRule]) -> String {
  let allow : Array[String] = []
  let deny : Array[String] = []
  let ask : Array[String] = []
  for rule in policy {
    match rule.decision {
      @model.Allow =>
        for tool in claude_tools(rule.capability) {
          push_once(allow, tool)
        }
      @model.Deny =>
        for tool in claude_tools(rule.capability) {
          push_once(deny, tool)
        }
      @model.Ask => {
        let tools = claude_tools(rule.capability)
        if tools.length() == 0 {
          push_once(ask, @model.capability_id(rule.capability))
        } else {
          for tool in tools {
            push_once(ask, tool)
          }
        }
      }
    }
  }
  let permissions = Json::object(
    Map([
      ("allow", Json::array(allow.map(fn(tool) { Json::string(tool) }))),
      ("deny", Json::array(deny.map(fn(tool) { Json::string(tool) }))),
    ]),
  )
  let extension = Json::object(
    Map([
      ("ask", Json::array(ask.map(fn(tool) { Json::string(tool) }))),
      (
        "note",
        Json::string(
          "Claude settings 不支持 ask 语义；ask 决策需由宿主审批流程承担。",
        ),
      ),
    ]),
  )
  let root = Json::object(
    Map([("permissions", permissions), ("x-agentsurface", extension)]),
  )
  root.stringify(indent=2)
}
