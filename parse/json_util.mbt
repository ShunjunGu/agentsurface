// JSON 解析与取值辅助。所有错误都用 String 返回，避免把解析错误
// 包装成不可读的异常；调用方决定是跳过还是报错。

///|
fn parse_json(text : String) -> Json? {
  let json = @json.parse(text) catch { (_ : @json.ParseError) => return None }
  Some(json)
}

///|
fn object_get(obj : Map[String, Json], key : String) -> Json? {
  obj.get(key)
}

///|
fn object_get_object(
  obj : Map[String, Json],
  key : String,
) -> Map[String, Json]? {
  match obj.get(key) {
    Some(Object(inner)) => Some(inner)
    _ => None
  }
}

///|
fn object_get_array(obj : Map[String, Json], key : String) -> Array[Json]? {
  match obj.get(key) {
    Some(Array(items)) => Some(items)
    _ => None
  }
}

///|
fn object_get_string(obj : Map[String, Json], key : String) -> String? {
  match obj.get(key) {
    Some(String(value)) => Some(value)
    _ => None
  }
}

///|
fn json_string_array(value : Json) -> Array[String] {
  let result : Array[String] = []
  match value {
    Array(items) =>
      for item in items {
        match item {
          String(text) => result.push(text)
          _ => ()
        }
      }
    String(text) => result.push(text)
    _ => ()
  }
  result
}
