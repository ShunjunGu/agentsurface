# 立项状态（2026-12-05）

## 一句话

把 Agent 项目的 5 类异构产物编译成能力图谱，并生成带解释的最小权限策略。

## 已完成

### 代码

| 模块 | 内容 |
| --- | --- |
| `model/` | 能力枚举（10 + unknown）、三态置信度、严重级别、组件、事实、发现、策略、报告 |
| `parse/` | MCP 配置、`tools/list` 快照、`SKILL.md`、宿主权限、脚本；项目发现层（深度 6 / 500 文件上限 / 跳过依赖目录） |
| `infer/` | server / tool / skill / settings / script 五类能力推断，全部带证据与 `explicit/inferred/unknown` |
| `graph/` | 组件 → 能力有向图，JSON + Mermaid 渲染 |
| `rules/` | 12 条项目级规则（AS001–AS012），settings 不参与组合规则 |
| `policy/` | 能力级 allow/ask/deny + 理由；Claude 权限投影（ask 放入扩展字段） |
| `report/` | text / JSON / SARIF 2.1.0 / Markdown |
| CLI | `scan` / `graph` / `policy` / `rules` / `version`；`--format` / `--out` / `--fail-on` / `--tools` |
| 退出码 | 0 未达阈值、1 达到阈值、2 用法或读取失败 |

### 测试与验证

| 项 | 结果 |
| --- | --- |
| `moon check --deny-warn` | 通过，零告警 |
| `moon test` | **35 / 35 通过** |
| risky fixture | 11 findings（3 critical / 3 high / 5 medium），默认退出码 1 |
| benign fixture | 0 findings，退出码 0 |
| mixed fixture | 1 low（AS011），`--fail-on high` 退出 0、`--fail-on low` 退出 1 |
| 不存在路径 | 退出码 2 |
| `--tools` 文件不可读 | 退出码 2（显式输入失败不静默） |
| `--fail-on none` | 退出码 0（已修复：阈值 < 0 直接放行） |
| SARIF | Python `json.load` 校验通过，`version=2.1.0`，结果数 = findings 数 |
| JSON 报告 / 策略 | schema 与计数校验通过 |
| 示例项目 | `examples/acme-agent` 输出 4 findings（AS001 / AS002 / AS012） |

### 文档与 CI

- `README.mbt.md`：定位、5 类输入、12 条规则、策略表、与相邻项目差异、限制；
- `docs/PLAN.md`：19 天实施计划与验收映射；
- `.github/workflows/ci.yml`：`moon update` → `--deny-warn` → `test` → native build → 三种退出码 → SARIF/JSON 校验 → graph 非空；
- `examples/acme-agent/`：可运行示例项目 + `examples/reports/` 预生成报告。

## 仓库与 CI

- 远端：`https://github.com/ShunjunGu/agentsurface`（public）
- 默认分支：`main`
- 标签：`v0.1.0`
- 提交：15 个
- CI：GitHub Actions **全绿**（`moon update` → `--deny-warn` → `test` → native build → 0/1/2 退出码 → SARIF/JSON 校验 → graph 非空）

## 环境事实（排错用）

- 工具链：`moon 0.1.20261104 (940aa18)`、`moonc v0.10.20+65efd5b93`；
- **`moonbitlang/x` 固定为 `0.5.6`**：0.5.8 起 `@io.UnexpectedEof` 不存在，0.5.10 需要 `moonbitlang/core/simd`，与本机工具链均不兼容；
- CI 固定 `version: 0.10.20+65efd5b93`，避免 runner 拉取最新工具链后同样出现 x 兼容问题；
- `String::substring` 已废弃，用切片 `s[:i].to_owned()`；
- `String::replace` 只替换首个匹配，替换全部用 `replace_all`；
- `Severity` 未派生 `Eq`（`#derive(Eq)` 触发 implicit impl 警告），比较用 `severity_rank`；
- `match` 分支直接跟 `for` 时，某些分支需要包 `{ }`；
- `moon fmt` 会把 `Int` 参数规范成 `Int32`，属正常行为。

## 待用户执行（我未自动执行）

| 项 | 原因 |
| --- | --- |
| `moon publish` 发布 mooncakes | 需要注册表登录/token |
| 12 月赛报名表 | 需要赛事群/飞书入口与账号 |
| 确认 12 月截止日期 | 官方未公开 |

### 建议提交批次

1. `chore: bootstrap agentsurface skeleton`
2. `feat(parse): project discovery and script parsing`
3. `feat(infer): script capability inference`
4. `feat(graph): capability graph and mermaid render`
5. `feat(rules): 12 project-level risk rules`
6. `feat(policy): least-privilege policy and claude projection`
7. `feat(report): text/json/sarif/markdown reporters`
8. `feat(cli): scan/graph/policy subcommands and exit codes`
9. `test: fixtures and integration tests`
10. `ci: github actions with pinned toolchain`
11. `docs: readme, plan, status and example project`
12. `chore: release 0.1.0`

## 验收映射

| 官方要求 | 状态 |
| --- | --- |
| MoonBit 为主 | ✅ 全部实现为 MoonBit |
| 公开仓库 | ✅ `github.com/ShunjunGu/agentsurface` |
| 可运行（README/示例/测试） | ✅ README + examples + 35 测试 |
| CI 覆盖 check/build/test | ✅ GitHub Actions 全绿 |
| 发布 mooncakes.io | ⏳ 待用户执行 `moon publish` |
| OSI 许可证 | ✅ Apache-2.0 |
| ≥10 个有效 commit | ⏳ 待用户按批次提交 |
| 可解释 | ✅ 每条事实带证据与置信度，每条策略带理由 |

## 已知限制

- 能力推断是关键词级，可能误报/漏报；不承诺零误报；
- 只支持 5 类输入；其他格式写入 unknowns；
- 策略是能力级，不是工具实例级；Claude 投影是粗粒度映射；
- 不分析 MCP 传输协议，不执行被扫描脚本；
- `settings.json` 只在 `.claude/` 或 `.codex/` 路径下被识别；直接扫描 `.claude` 目录时根级 settings 不会被采集（后续可加根目录特判）。
