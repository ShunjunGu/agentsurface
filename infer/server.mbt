// MCP server 配置的能力推断。
// command/args 是显式启动行为；env 只读取键名；url 是显式网络端点。

///|
pub fn infer_server(
  server : @parse.McpServerSpec,
  source : String,
) -> Array[@model.CapabilityFact] {
  let component_id = "mcp:" + server.name
  let facts : Array[@model.CapabilityFact] = []

  match server.command {
    Some(command) =>
      if command != "" {
        facts.push(
          make_fact(
            component_id,
            @model.ProcessSpawn,
            @model.Explicit,
            "配置声明了启动命令: " + command,
            source,
          ),
        )
        let lowered = command.to_lower()
        if contains_any(lowered, ["bash", "sh", "cmd", "powershell", "zsh"]) {
          facts.push(
            make_fact(
              component_id,
              @model.ShellExec,
              @model.Explicit,
              "启动命令是 shell: " + command,
              source,
            ),
          )
        }
      }
    None => ()
  }

  for arg in server.args {
    let lowered = arg.to_lower()
    if contains_any(lowered, [
        "npx", "uvx", "python", "node", "deno", "bun", "java",
      ]) {
      facts.push(
        make_fact(
          component_id,
          @model.ProcessSpawn,
          @model.Explicit,
          "启动参数包含运行时: " + arg,
          source,
        ),
      )
    }
  }

  for key in server.env_keys {
    let lowered = key.to_lower()
    if contains_any(lowered, [
        "token", "secret", "key", "password", "credential",
      ]) {
      facts.push(
        make_fact(
          component_id,
          @model.SecretsRead,
          @model.Inferred,
          "环境变量键名疑似凭据: " + key,
          source,
        ),
      )
    }
  }

  match server.url {
    Some(url) =>
      if url != "" {
        facts.push(
          make_fact(
            component_id,
            @model.NetEgress,
            @model.Explicit,
            "配置声明了远程端点: " + url,
            source,
          ),
        )
        if url_is_plain_http(url) {
          facts.push(
            make_fact(
              component_id,
              @model.Unknown("plain-http-endpoint"),
              @model.Inferred,
              "远程端点是明文 HTTP，缺少传输层加密: " + url,
              source,
            ),
          )
        }
      }
    None => ()
  }

  dedupe_facts(facts)
}
