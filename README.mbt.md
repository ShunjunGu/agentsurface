# agentsurface

把 Agent 项目的异构产物编译成一张能力图谱，并生成一份带解释的最小权限策略。

Compile an Agent project's MCP configs, tool snapshots, skills, scripts, and permissions into a capability graph and a least-privilege policy.

## 为什么

一个 Agent 项目通常由多类产物组成：`mcp.json`、`tools/list` 快照、`SKILL.md`、技能目录里的脚本、宿主权限设置。现有工具只回答局部问题：

- `mcpscan` 检查单个 `tools/list` 快照有没有投毒；
- `moongate` 在运行时拦截 MCP 流量；
- `moonskill` 检查 `SKILL.md` 格式是否合规；
- `configscope` 检查配置契约是否兼容。

没有人回答项目级问题：**这个 Agent 到底能读什么、写什么、连哪里、以谁的身份执行？部署前应该允许什么、拒绝什么？**

agentsurface 就是这个问题的最小实现：静态、可解释、可门禁。

## 它做什么

1. **发现**：从项目根目录收集 5 类输入，跳过依赖/构建目录，记录所有无法读取或无法解析的项；
2. **推断**：把每个组件的能力归类到 10 个能力类别，并标注 `explicit` / `inferred` / `unknown`；
3. **成图**：输出组件 → 能力的有向图（JSON + Mermaid）；
4. **规则**：12 条项目级风险规则，覆盖能力组合、明文端点、过宽权限、破坏性脚本；
5. **策略**：为每个能力生成 `allow` / `ask` / `deny` 决策与理由，并投影成 Claude 权限设置；
6. **报告**：text / JSON / SARIF 2.1.0 / Markdown，退出码可直接做 CI 门禁。

## 快速开始

```bash
moon build --target native

# 扫描项目，默认发现 high/critical 时退出码为 1
./_build/native/debug/build/cmd/main/main.exe scan fixtures/risky-agent

# 输出能力图谱
./_build/native/debug/build/cmd/main/main.exe graph fixtures/risky-agent

# 生成 Claude 风格的权限设置
./_build/native/debug/build/cmd/main/main.exe policy fixtures/risky-agent --format claude

# 列出规则
./_build/native/debug/build/cmd/main/main.exe rules
```

Windows 下二进制路径为 `_build/native/debug/build/cmd/main/main.exe`；也可以直接用 `moon run cmd/main -- scan fixtures/risky-agent`（注意 `moon run` 会掩盖退出码）。

### 命令

| 命令 | 说明 |
| --- | --- |
| `scan <dir> [--format text\|json\|sarif\|md] [--out <file>] [--fail-on critical\|high\|medium\|low\|none] [--tools <file>]...` | 扫描并输出报告 |
| `graph <dir> [--format mermaid\|json] [--out <file>]` | 只输出能力图谱 |
| `policy <dir> [--format json\|claude] [--out <file>]` | 只输出最小权限策略 |
| `rules` | 列出规则 ID、级别与名称 |
| `version` | 版本 |

退出码：`0` 未达到阈值；`1` 达到阈值；`2` 用法或读取失败。

## 输入

| 类型 | 文件 | 说明 |
| --- | --- | --- |
| MCP 配置 | `mcp.json` / `.mcp.json` / `claude_desktop_config.json` | 读取启动命令、参数、env 键名、远程 URL；不读取 env 值 |
| 工具快照 | `tools.json` / `tools-list.json` / `*.tools.json` | 接受裸 `{"tools":[...]}` 与 JSON-RPC `{"result":{"tools":[...]}}` |
| 技能包 | `SKILL.md` | 解析 frontmatter 与正文；支持 `allowed-tools` |
| 宿主权限 | `.claude/settings.json` / `.codex/settings.json` | 只读 `permissions.allow` / `permissions.deny` |
| 技能脚本 | `SKILL.md` 同目录下的 `.sh/.ps1/.py/.js/.ts` | 只提取关键词信号，不做语法分析 |

目录遍历深度上限 6，文件数上限 500，跳过 `.git`、`node_modules`、`_build`、`.mooncakes`、`dist`、`target` 等。

## 输出

### 能力类别

`fs.read`、`fs.write`、`net.egress`、`shell.exec`、`secrets.read`、`db.query`、`browser.control`、`clipboard`、`process.spawn`、`model.call`，以及 `unknown:<raw>`。

每条能力事实都带：

- `confidence`：`explicit`（配置/声明直说）、`inferred`（关键词推断）、`unknown`（不可判定）；
- `evidence`：命中的原文或规则说明；
- `source`：来自哪个文件。

### 风险规则

| ID | 级别 | 条件 |
| --- | --- | --- |
| AS001 | Critical | 同一组件同时具备 `secrets.read` 与 `net.egress` |
| AS002 | High | 同一组件同时具备 `fs.read` 与 `shell.exec` |
| AS003 | High | 权限设置 allow 包含 `*` / `all` |
| AS004 | Medium | 远程端点为明文 `http://` |
| AS005 | High | 脚本包含破坏性命令（`rm -rf`、`chmod 777`、写系统路径） |
| AS006 | Medium | 同一组件同时具备 `secrets.read` 与 `model.call` |
| AS007 | Medium | 同一组件同时具备 `fs.write` 与 `net.egress` |
| AS008 | Medium | 存在 `shell.exec` / `secrets.read`，但没有对应 deny |
| AS009 | Medium | 同一组件同时具备 `browser.control` 与 `secrets.read` |
| AS010 | Low | 同一组件同时具备 `clipboard` 与 `net.egress` |
| AS011 | Low | 工具无可判定能力信号 |
| AS012 | Medium | 同一组件同时具备 `process.spawn` 与 `secrets.read` |

`settings` 是权限声明而不是执行组件，因此不参与组合规则；权限层面的问题由 AS003 / AS008 负责。

### 策略

| 能力 | 默认决策 |
| --- | --- |
| `fs.read`、`model.call` | allow |
| `fs.write`、`net.egress`、`shell.exec`、`db.query`、`browser.control`、`process.spawn` | ask |
| `secrets.read` | ask；若存在 AS001 则 deny |
| `clipboard` | deny |
| `unknown:*` | ask，需人工审阅 |

Claude 投影只输出 `allow` / `deny`；`ask` 放在 `x-agentsurface.ask` 扩展字段，因为 Claude settings 没有 ask 语义。

## 与相邻项目的区别

| 项目 | 它做什么 | agentsurface 的差异 |
| --- | --- | --- |
| `mcpscan` | 单个 `tools/list` 快照的投毒/隐藏能力检测 | 本项目是项目级、多产物；可把工具快照作为输入之一 |
| `moongate` | 运行时 MCP 策略执行、密钥替身、审批 | 本项目在部署前做静态能力盘点与策略生成，不代理流量 |
| `moonskill` | `SKILL.md` 格式校验 | 本项目看技能声明的能力、正文信号与脚本，输出策略 |
| `configscope` | 配置契约兼容性 | 本项目分析能力与风险，不做兼容性判定 |
| `moonjail` / `moonpermit` / `promptgate` | 运行时沙箱、最小权限执行、工具调用拦截 | 本项目不执行、不拦截；只做部署前的静态盘点与策略文件 |
| `permscope` | 浏览器 Permissions-Policy 审计 | 本项目审计 Agent 项目产物，不是 Web 响应头 |
| `runledger` | Agent 日志离线审计 | 本项目分析部署前配置与代码，不分析事后日志 |

## 设计原则

- **不做运行时**：不代理、不拦截、不审批、不做代码级数据流分析；
- **不承诺零误报**：推断层用三态标注，报告头部列出未知项；
- **可解释**：每条事实有证据，每条策略有理由，每条规则有修复建议；
- **纯计算 + 文件 IO**：不依赖 `async`，可在 1.0 RC 期间保持稳定。

## 开发

```bash
moon check --deny-warn
moon test
moon fmt
moon info
```

当前环境事实：`moon 0.1.20261104`、`moonc v0.10.20+65efd5b93`；`moonbitlang/x` 固定为 `0.5.6`（更新版本与本机工具链存在 API 漂移）。

## 限制

- 只支持 5 类输入；其他格式会写入 unknowns；
- 能力推断基于名称/描述/schema/正文关键词，可能误报或漏报；
- 策略是能力级而不是工具实例级；Claude 投影是粗粒度映射；
- 不分析 MCP 传输协议，也不执行任何被扫描的脚本。

## 许可证

Apache-2.0。
