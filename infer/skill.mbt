// Skill 包的能力推断。
// `allowed-tools` 是显式声明；正文中的命令、URL、路径与凭据引用是推断信号。

///|
pub fn infer_skill(
  skill : @parse.SkillSpec,
  source : String,
) -> Array[@model.CapabilityFact] {
  let component_id = "skill:" + skill.name
  let facts : Array[@model.CapabilityFact] = []

  for tool in skill.allowed_tools {
    let lowered = tool.to_lower()
    if contains_any(lowered, ["bash", "shell", "exec", "run_command"]) {
      facts.push(
        make_fact(
          component_id,
          @model.ShellExec,
          @model.Explicit,
          "allowed-tools 声明了命令执行: " + tool,
          source,
        ),
      )
    } else if contains_any(lowered, ["read", "glob", "grep", "list"]) {
      facts.push(
        make_fact(
          component_id,
          @model.FsRead,
          @model.Explicit,
          "allowed-tools 声明了文件读取: " + tool,
          source,
        ),
      )
    } else if contains_any(lowered, ["write", "edit", "create"]) {
      facts.push(
        make_fact(
          component_id,
          @model.FsWrite,
          @model.Explicit,
          "allowed-tools 声明了文件写入: " + tool,
          source,
        ),
      )
    } else if contains_any(lowered, ["webfetch", "websearch", "fetch", "http"]) {
      facts.push(
        make_fact(
          component_id,
          @model.NetEgress,
          @model.Explicit,
          "allowed-tools 声明了网络访问: " + tool,
          source,
        ),
      )
    } else if contains_any(lowered, ["task", "agent", "subagent"]) {
      facts.push(
        make_fact(
          component_id,
          @model.ProcessSpawn,
          @model.Explicit,
          "allowed-tools 声明了子任务/子代理: " + tool,
          source,
        ),
      )
    }
  }

  let body = skill.body.to_lower()
  if contains_any(body, ["curl ", "wget ", "http://", "https://", "fetch("]) {
    facts.push(
      make_fact(
        component_id,
        @model.NetEgress,
        @model.Inferred,
        "技能正文包含网络请求信号",
        source,
      ),
    )
  }
  if contains_any(body, [
      "bash ", "sh ", "python ", "node ", "npm ", "uv ", "pip ", "make ",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.ShellExec,
        @model.Inferred,
        "技能正文包含命令执行信号",
        source,
      ),
    )
  }
  if contains_any(body, [
      "$token", "$api_key", "$api_token", "$secret", "$password", "api_token", "access_token",
      "password=", "api_key=", "authorization:", "bearer ",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.SecretsRead,
        @model.Inferred,
        "技能正文包含凭据引用信号",
        source,
      ),
    )
  }
  if contains_any(body, ["rm -rf", "chmod ", "chown ", "> /", "truncate "]) {
    facts.push(
      make_fact(
        component_id,
        @model.FsWrite,
        @model.Inferred,
        "技能正文包含破坏性文件操作信号",
        source,
      ),
    )
  }

  dedupe_facts(facts)
}
