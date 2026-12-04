# agentsurface 实施计划

- 项目：Agent 项目能力图谱与最小权限策略生成器
- 仓库：`2026_Dec_1/agentsurface`
- 制定日期：2026-12-05
- 内部截止：2026-12-24（19 天）
- 状态：执行中

---

## 1. 一句话定位

把一个 Agent 项目（MCP 配置、工具定义、技能包、权限设置、脚本）编译成一张能力图谱，并生成一份带解释的最小权限策略。

## 2. 要解决的问题

Agent 项目已经由多个异构产物组成，但现有工具只回答局部问题：

- `mcpscan`：单个 `tools/list` 快照有没有投毒；
- `moongate`：运行时拦截 MCP 流量；
- `moonskill`：`SKILL.md` 格式是否合规；
- `configscope`：配置契约是否兼容。

没有人回答项目级问题：**这个 Agent 到底能读什么、写什么、连哪里、以谁的身份执行？部署前应该允许什么、拒绝什么？**

## 3. 明确不做（防范围膨胀）

- 不做运行时代理、拦截、审批；
- 不做 LLM 判断与代码级数据流分析；
- 不覆盖全部 MCP 传输协议；
- 不做漏洞利用；
- 策略生成只做两种格式：原生能力策略 JSON + Claude 权限投影。

## 4. 输入与输出

### 输入（5 类）

| 类型 | 文件 | 解析器 |
| --- | --- | --- |
| MCP 配置 | `mcp.json` / `.mcp.json` / `claude_desktop_config.json` | `parse/mcp_config.mbt` |
| 工具快照 | `tools/list` JSON（裸结果或 JSON-RPC 响应） | `parse/tools_snapshot.mbt` |
| 技能包 | `SKILL.md`（frontmatter + 正文） | `parse/skill_md.mbt` |
| 宿主权限 | `.claude/settings.json` 等 | `parse/settings.mbt` |
| 技能脚本 | 技能目录下的 `.sh/.ps1/.py/.js/.ts` | `parse/script.mbt` |

### 输出（4 类）

1. **能力图谱**：组件 → 能力的有向图，JSON + Mermaid；
2. **风险发现**：12 条规则，带规则 ID、严重级别、证据、修复建议；
3. **最小权限策略**：能力 → allow / ask / deny + 理由；Claude 权限投影；
4. **报告**：text / JSON / SARIF 2.1.0 / Markdown。

## 5. 架构

```
agentsurface/                 # 根包：CLI 编排、退出码、库入口
├── model/                    # 数据模型（已完成）
├── parse/                    # 5 类输入解析（4 类已完成，补 script + project）
├── infer/                    # 能力推断（4 类已完成，补 script）
├── graph/                    # 图谱构建与 Mermaid/JSON 渲染
├── rules/                    # 12 条风险规则
├── policy/                   # 策略合成与 Claude 投影
├── report/                   # text / JSON / SARIF / Markdown
├── cmd/main/                 # 可执行入口
├── fixtures/                 # 3 个 fixture：risky / benign / mixed
└── docs/                     # 本计划、验收映射、演示脚本
```

数据流：

```
discover_project(root) -> ProjectLoad
        │
        ├─ parse_* ──> specs
        ├─ infer_* ──> CapabilityFact[]
        │
        └─ build_report() ──> Report { components, facts, findings, policy, unknowns }
                                   │
                                   ├─ graph::build / render
                                   ├─ report::text|json|sarif|markdown
                                   └─ policy::json|claude
```

## 6. 里程碑

| 阶段 | 日期 | 交付 | 退出判据 |
| --- | --- | --- | --- |
| P0 基线与选型 | 12/05 | 评分报告、本计划、基线零告警 | `moon check --deny-warn` 通过 |
| P1 输入层 | 12/05–12/07 | `parse/project.mbt`、`parse/script.mbt`、`infer/script.mbt` | 5 类输入各 1 组正/负单测 |
| P2 图谱 + 规则 | 12/08–12/10 | `graph/`、`rules/`（12 条） | 3 个 fixture 输出图谱与 findings |
| P3 策略 + 报告 | 12/11–12/13 | `policy/`、`report/` 四格式 | 端到端 `scan` 四格式可输出 |
| P4 CLI + 集成测试 | 12/14–12/16 | `scan/graph/policy/rules/version`，退出码 0/1/2 | native 二进制实测三种退出码 |
| P5 CI + 文档 | 12/17–12/19 | GitHub Actions、README、真实项目扫描 ≥3 | CI 全绿，README 含用法与局限 |
| P6 发布打磨 | 12/20–12/22 | `moon info && moon fmt`、mooncakes 发布、验收材料 | 包可 `moon add` |
| P7 缓冲 | 12/23–12/24 | 修复、补测、验收清单 | 逐项勾选 |

## 7. 规则清单

| ID | 级别 | 条件 |
| --- | --- | --- |
| AS001 | Critical | 同一组件同时具备 `secrets.read` 与 `net.egress` |
| AS002 | High | 同一组件同时具备 `fs.read` 与 `shell.exec` |
| AS003 | High | 权限设置 allow 包含 `*` / `all` |
| AS004 | Medium | 远程端点为明文 `http://` |
| AS005 | High | 脚本包含破坏性命令（`rm -rf`、`chmod 777`、写系统路径） |
| AS006 | Medium | 同一组件同时具备 `secrets.read` 与 `model.call` |
| AS007 | Medium | 同一组件同时具备 `fs.write` 与 `net.egress` |
| AS008 | Medium | 存在 `shell.exec` / `secrets.read`，但设置中没有对应 deny |
| AS009 | Medium | 同一组件同时具备 `browser.control` 与 `secrets.read` |
| AS010 | Low | 同一组件同时具备 `clipboard` 与 `net.egress` |
| AS011 | Low | 工具无可判定能力信号 |
| AS012 | Medium | 同一组件同时具备 `process.spawn` 与 `secrets.read` |

## 8. 验收映射

| 官方要求 | 本项目对应 |
| --- | --- |
| MoonBit 为主 | 解析、推断、图谱、规则、策略、报告全部 MoonBit |
| 公开仓库 + ≥10 有效 commit | 按阶段提交；提交动作由用户执行 |
| README / 示例 / 测试 | 3 个 fixture + CLI 示例 + 单测/集成测试 |
| CI 覆盖 check/build/test | GitHub Actions，`--deny-warn` |
| 发布 mooncakes.io | `ShunjunGu/agentsurface` 0.1.0 |
| OSI 许可证 | Apache-2.0（已就位） |
| 可解释 | 每条事实带 `explicit/inferred/unknown` 与证据文本；每条策略带理由 |

## 9. 风险与削减

| 风险 | 削减 |
| --- | --- |
| 范围膨胀 | 第 3 节「明确不做」；策略只做两种格式 |
| 推断误报 | 三态标注；报告头部列未知项；不承诺零误报 |
| 与 mcpscan 混淆 | README 单列「与 mcpscan 的区别」；输入/输出完全不同 |
| 时间不足 | 12/10 前必须打通端到端；否则降级到 mcp-semver |
| git 提交 | 按全局规则不自动提交；每阶段给出建议 commit message 与文件清单 |

## 10. 建议提交批次（由用户执行）

1. `chore: bootstrap agentsurface skeleton` — 现有骨架 + 元数据
2. `feat(parse): project discovery and script parsing`
3. `feat(infer): script capability inference`
4. `feat(graph): capability graph and mermaid render`
5. `feat(rules): 12 risk rules`
6. `feat(policy): least-privilege policy and claude projection`
7. `feat(report): text/json/sarif/markdown reporters`
8. `feat(cli): scan/graph/policy subcommands and exit codes`
9. `test: fixtures and integration tests`
10. `ci: github actions`
11. `docs: readme, limitations, comparison`
12. `chore: release 0.1.0`
