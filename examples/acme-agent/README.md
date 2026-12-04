# acme-agent（示例项目）

一个用于演示 agentsurface 扫描效果的 Agent 项目，包含：

- `.mcp.json`：两个 MCP server，其中一个同时具备凭据与远程端点；
- `.claude/settings.json`：显式 allow / deny；
- `skills/release/SKILL.md`：声明 Read + Bash，正文引用发布脚本；
- `skills/release/scripts/release.sh`：包含 `curl` 与 `$RELEASE_TOKEN`；
- `snapshots/tools.tools.json`：4 个工具定义。

在这个目录上运行：

```bash
agentsurface scan . --fail-on high
agentsurface graph . --out graph.mmd
agentsurface policy . --format claude --out claude-settings.json
```

预期：至少命中 AS001（凭据 + 出站）、AS002（读文件 + 命令执行）、AS012（派生进程 + 凭据）。
