// 技能目录下的脚本输入。脚本不做语法解析，只保留原文供推断层
// 做关键词信号提取；这样既覆盖 shell / Python / JS，又不引入语言前端。

///|
pub(all) struct ScriptSpec {
  name : String
  text : String
}

///|
pub fn parse_script(path : String, text : String) -> ScriptSpec {
  return { name: path, text, }
}
