// `mcp.json` / `.mcp.json` / `claude_desktop_config.json` 解析。
// 只提取与能力分析相关的字段：启动命令、参数、环境变量键、远程 URL。
// 不读取环境变量值，不执行任何命令。

///|
pub(all) struct McpServerSpec {
  name : String
  command : String?
  args : Array[String]
  env_keys : Array[String]
  url : String?
}

///|
pub fn parse_mcp_config(text : String) -> Result[Array[McpServerSpec], String] {
  let json = match parse_json(text) {
    Some(value) => value
    None => return Err("invalid JSON")
  }
  let root = match json {
    Object(obj) => obj
    _ => return Err("top-level JSON must be an object")
  }
  let servers = match object_get_object(root, "mcpServers") {
    Some(obj) => obj
    None => return Err("missing mcpServers object")
  }
  let specs : Array[McpServerSpec] = []
  for pair in servers.iter() {
    let (name, value) = pair
    match value {
      Object(server) => {
        let command = object_get_string(server, "command")
        let url = object_get_string(server, "url")
        let args : Array[String] = []
        match object_get_array(server, "args") {
          Some(items) =>
            for item in items {
              match item {
                String(text) => args.push(text)
                _ => ()
              }
            }
          None => ()
        }
        let env_keys : Array[String] = []
        match object_get_object(server, "env") {
          Some(env) =>
            for env_pair in env.iter() {
              let (key, _) = env_pair
              env_keys.push(key)
            }
          None => ()
        }
        specs.push({ name, command, args, env_keys, url, })
      }
      _ => ()
    }
  }
  Ok(specs)
}
