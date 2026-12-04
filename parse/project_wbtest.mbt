// 项目发现层的纯函数测试：分类规则与路径判断。

///|
test "classify recognizes known inputs" {
  assert_eq(classify("mcp.json", "mcp.json"), "mcp_config")
  assert_eq(classify(".mcp.json", ".mcp.json"), "mcp_config")
  assert_eq(
    classify("claude_desktop_config.json", "claude_desktop_config.json"),
    "mcp_config",
  )
  assert_eq(classify("settings.json", ".claude/settings.json"), "settings")
  assert_eq(
    classify("settings.local.json", ".claude/settings.local.json"),
    "settings",
  )
  assert_eq(classify("settings.json", "settings.json"), "")
  assert_eq(classify("SKILL.md", "skills/deploy/SKILL.md"), "skill")
  assert_eq(
    classify("tools.tools.json", "snapshots/tools.tools.json"),
    "tools_snapshot",
  )
  assert_eq(classify("tools.json", "snapshots/tools.json"), "tools_snapshot")
  assert_eq(classify("deploy.sh", "skills/deploy/scripts/deploy.sh"), "script")
  assert_eq(classify("README.md", "README.md"), "")
}

///|
test "dirname and under_any" {
  assert_eq(dirname("skills/deploy/SKILL.md"), "skills/deploy")
  assert_eq(dirname("SKILL.md"), "")
  assert_true(under_any("skills/deploy/scripts/deploy.sh", ["skills/deploy"]))
  assert_false(under_any("scripts/deploy.sh", ["skills/deploy"]))
  assert_true(under_any("deploy.sh", [""]))
  assert_false(under_any("scripts/deploy.sh", [""]))
}
