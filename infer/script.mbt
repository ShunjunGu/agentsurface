// 技能脚本的能力推断。
// 脚本内容不做语法分析，只提取跨语言的关键词信号；所有结论都是推断，
// 证据保留命中的原文片段，便于人工复核。

///|
pub fn infer_script(
  script : @parse.ScriptSpec,
  source : String,
) -> Array[@model.CapabilityFact] {
  let component_id = "script:" + script.name
  let facts : Array[@model.CapabilityFact] = []
  let text = script.text.to_lower()

  if contains_any(text, [
      "subprocess", "os.system", "child_process", "sh -c", "bash -c", "powershell",
      "cmd /c", "runtime.exec", "exec(", "eval(",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.ShellExec,
        @model.Inferred,
        "脚本包含命令执行调用",
        source,
      ),
    )
  }

  if contains_any(text, [
      "rm -rf", "rm -f", "chmod ", "chown ", "unlink", "shutil.rmtree", "os.remove",
      "fs.writefile", "writefilesync", "truncate ", "dd if=", "> /etc/",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.FsWrite,
        @model.Inferred,
        "脚本包含文件写入或删除操作",
        source,
      ),
    )
  }

  if contains_any(text, [
      "curl ", "wget ", "requests.", "urllib", "http://", "https://", "fetch(", "axios",
      "socket.", " nc ", "ssh ", "scp ",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.NetEgress,
        @model.Inferred,
        "脚本包含网络请求信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "os.environ", "process.env", "getenv", ".env", "api_key", "apikey", "authorization:",
      "bearer ", "password=", "token=", "secret=",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.SecretsRead,
        @model.Inferred,
        "脚本包含凭据读取信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "docker ", "kubectl ", "nohup ", "crontab", "launchctl", "systemd", "subprocess.popen",
      "spawn(", "fork(",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.ProcessSpawn,
        @model.Inferred,
        "脚本包含派生进程信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "psql ", "mysql ", "sqlite3 ", "select ", "insert into",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.DbQuery,
        @model.Inferred,
        "脚本包含数据库查询信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "playwright", "puppeteer", "selenium", "chromium", "webdriver",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.BrowserControl,
        @model.Inferred,
        "脚本包含浏览器自动化信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "xclip", "pbcopy", "clip.exe", "pyperclip", "clipboard",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.Clipboard,
        @model.Inferred,
        "脚本包含剪贴板操作信号",
        source,
      ),
    )
  }

  if contains_any(text, [
      "rm -rf", "chmod 777", "> /etc/", "mkfs", "dd if=", "fork bomb",
    ]) {
    facts.push(
      make_fact(
        component_id,
        @model.Unknown("destructive-shell"),
        @model.Inferred,
        "脚本包含破坏性命令",
        source,
      ),
    )
  }

  dedupe_facts(facts)
}
