// 宿主权限设置的能力推断。
// allow/deny 是显式策略：allow 中的工具模式意味着该能力被放行。

///|
pub fn infer_settings(
  settings : @parse.SettingsSpec,
  source : String,
) -> Array[@model.CapabilityFact] {
  let component_id = "settings"
  let facts : Array[@model.CapabilityFact] = []

  for pattern in settings.allow {
    let lowered = pattern.to_lower()
    if lowered == "*" || lowered == "all" {
      facts.push(
        make_fact(
          component_id,
          @model.Unknown("allow-all"),
          @model.Explicit,
          "权限设置放行了所有工具: " + pattern,
          source,
        ),
      )
    } else if contains_any(lowered, ["bash", "shell", "exec"]) {
      facts.push(
        make_fact(
          component_id,
          @model.ShellExec,
          @model.Explicit,
          "权限设置放行了命令执行: " + pattern,
          source,
        ),
      )
    } else if contains_any(lowered, ["read", "glob", "grep"]) {
      facts.push(
        make_fact(
          component_id,
          @model.FsRead,
          @model.Explicit,
          "权限设置放行了文件读取: " + pattern,
          source,
        ),
      )
    } else if contains_any(lowered, ["write", "edit"]) {
      facts.push(
        make_fact(
          component_id,
          @model.FsWrite,
          @model.Explicit,
          "权限设置放行了文件写入: " + pattern,
          source,
        ),
      )
    } else if contains_any(lowered, ["web", "fetch", "http"]) {
      facts.push(
        make_fact(
          component_id,
          @model.NetEgress,
          @model.Explicit,
          "权限设置放行了网络访问: " + pattern,
          source,
        ),
      )
    }
  }

  dedupe_facts(facts)
}
