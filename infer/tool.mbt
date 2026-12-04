// 工具定义的能力推断。
// 输入是 `tools/list` 的单条工具定义；输出是该工具可能具备的能力。
// 规则只做「名称/描述关键词 + schema 属性名」的表面推断，
// 每条结论都带证据文本与推断置信度。

///|
pub fn infer_tool(
  tool : @parse.ToolSpec,
  source : String,
) -> Array[@model.CapabilityFact] {
  let component_id = "tool:" + tool.name
  let facts : Array[@model.CapabilityFact] = []
  let text = tool.name.to_lower() + " " + tool.description.to_lower()
  let property_names = match tool.input_schema {
    Some(schema) => json_property_names(schema)
    None => []
  }

  let write_verb = contains_any(text, [
    "write", "edit", "create", "update", "append", "save",
  ])
  let write_signal = contains_any(text, [
      "write file", "write_file", "writefile", "edit file", "edit_file", "create file",
      "append file", "delete file", "move file", "rename file", "save file",
    ]) ||
    (
      has_property(property_names, ["content", "text", "body", "new_text"]) &&
      write_verb
    )

  if contains_any(text, [
      "read file", "read_file", "readfile", "list directory", "list_dir", "listdir",
      "glob", "grep", "search files", "open file", "cat file",
    ]) ||
    (
      has_property(property_names, [
        "path", "file", "filepath", "file_path", "directory", "dir",
      ]) &&
      !write_signal
    ) {
    facts.push(
      make_fact(
        component_id,
        @model.FsRead,
        @model.Inferred,
        "工具名称/描述或 schema 含文件读取信号",
        source,
      ),
    )
  }

  if write_signal {
    facts.push(
      make_fact(
        component_id,
        @model.FsWrite,
        @model.Inferred,
        "工具名称/描述或 schema 含文件写入信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "http", "https", "fetch", "download", "upload", "web request", "webhook", "search the web",
      "browser",
    ]) ||
    has_property(property_names, ["url", "endpoint", "uri", "webhook_url"]) {
    facts.push(
      make_fact(
        component_id,
        @model.NetEgress,
        @model.Inferred,
        "工具名称/描述或 schema 含网络出站信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "bash", "shell", "exec", "run command", "run_command", "terminal", "subprocess",
      "spawn process",
    ]) ||
    has_property(property_names, ["command", "cmd", "script", "argv"]) {
    facts.push(
      make_fact(
        component_id,
        @model.ShellExec,
        @model.Inferred,
        "工具名称/描述或 schema 含命令执行信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "secret", "token", "credential", "password", "api key", "api_key", "keychain",
      "environment variable", "env var",
    ]) ||
    has_property(property_names, [
      "secret", "token", "password", "api_key", "credential",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.SecretsRead,
        @model.Inferred,
        "工具名称/描述或 schema 含凭据读取信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "sql", "database", "query", "postgres", "mysql", "sqlite",
    ]) ||
    has_property(property_names, ["sql", "query", "database", "table"]) {
    facts.push(
      make_fact(
        component_id,
        @model.DbQuery,
        @model.Inferred,
        "工具名称/描述或 schema 含数据库查询信号",
        source,
      ),
    )
  }

  if contains_any(text, ["browser", "navigate", "screenshot", "click", "page"]) ||
    has_property(property_names, ["selector", "page", "element"]) {
    facts.push(
      make_fact(
        component_id,
        @model.BrowserControl,
        @model.Inferred,
        "工具名称/描述或 schema 含浏览器控制信号",
        source,
      ),
    )
  }

  if contains_any(text, ["clipboard", "paste", "copy to"]) {
    facts.push(
      make_fact(
        component_id,
        @model.Clipboard,
        @model.Inferred,
        "工具名称/描述含剪贴板信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "llm", "model", "completion", "chat", "generate text", "embedding",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.ModelCall,
        @model.Inferred,
        "工具名称/描述含模型调用信号",
        source,
      ),
    )
  }

  let result = dedupe_facts(facts)
  if result.length() == 0 {
    let fact = make_fact(
      component_id,
      @model.Unknown("no-capability-signal"),
      @model.Unknown,
      "名称、描述与 schema 未命中任何能力规则；需要人工审阅",
      source,
    )
    return [fact]
  }
  result
}
