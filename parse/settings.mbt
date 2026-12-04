// 宿主权限设置解析（Claude/Codex 风格的 `settings.json`）。
// 只读取 permissions.allow / permissions.deny；不解释其余字段。

///|
pub(all) struct SettingsSpec {
  allow : Array[String]
  deny : Array[String]
}

///|
pub fn parse_settings(text : String) -> Result[SettingsSpec, String] {
  let json = match parse_json(text) {
    Some(value) => value
    None => return Err("invalid JSON")
  }
  let root = match json {
    Object(obj) => obj
    _ => return Err("top-level JSON must be an object")
  }
  let permissions = object_get_object(root, "permissions")
  let allow : Array[String] = []
  let deny : Array[String] = []
  match permissions {
    Some(obj) => {
      match obj.get("allow") {
        Some(value) =>
          for item in json_string_array(value) {
            allow.push(item)
          }
        None => ()
      }
      match obj.get("deny") {
        Some(value) =>
          for item in json_string_array(value) {
            deny.push(item)
          }
        None => ()
      }
    }
    None => ()
  }
  return Ok({ allow, deny, })
}
