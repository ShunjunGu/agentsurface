# agentsurface

**把一个 Agent 项目的异构产物编译成一张能力图谱，并生成一份带解释的最小权限策略。**

MCP 配置、`tools/list` 快照、`SKILL.md`、技能脚本、宿主权限 —— 一次静态扫描，回答项目级问题：**这个 Agent 到底能读什么、写什么、连哪里、以谁的身份执行？**

[![agentsurface 30 秒宣传片](promo/agentsurface-promo-preview.gif)](promo/agentsurface-promo.mp4)

▶ **点击动图播放完整 30 秒宣传片**（1920×1080 · 60fps）· [动画源文件](promo/agentsurface-promo.html) · [提示词卡](promo/PROMPT.md)

## 它做什么

- **发现**：收集 5 类输入，跳过依赖与构建目录，记录所有无法读取或解析的项
- **推断**：把每个组件归类到 10 类能力，标注 `explicit` / `inferred` / `unknown`
- **成图**：输出组件 → 能力的有向图（JSON + Mermaid）
- **规则**：12 条项目级风险规则，覆盖能力组合、明文端点、过宽权限、破坏性脚本
- **策略**：为每个能力生成 `allow` / `ask` / `deny` 决策与理由，并投影成 Claude 权限设置
- **报告**：text / JSON / SARIF 2.1.0 / Markdown，退出码可直接做 CI 门禁

## 快速开始

```bash
moon build --target native

# 扫描项目；存在 high/critical 时退出码为 1
./_build/native/debug/build/cmd/main/main.exe scan fixtures/risky-agent

# 能力图谱 / 最小权限策略 / 规则清单
./_build/native/debug/build/cmd/main/main.exe graph fixtures/risky-agent
./_build/native/debug/build/cmd/main/main.exe policy fixtures/risky-agent --format claude
./_build/native/debug/build/cmd/main/main.exe rules
```

Windows 下二进制路径为 `_build/native/debug/build/cmd/main/main.exe`。

## 文档

- [完整说明（输入、规则、策略、设计边界）](README.mbt.md)
- [演示与示例输出](docs/DEMO.md)
- [设计与路线图](docs/PLAN.md)
- [项目状态](docs/STATUS.md)
- [宣传片制作说明](promo/README.md)

## 与相邻项目的区别

`mcpscan` 检查单个工具快照；`moongate` 在运行时拦截 MCP 流量；`moonskill` 校验 `SKILL.md` 格式；`configscope` 检查配置契约。agentsurface 做的是**部署前的项目级静态能力盘点与最小权限策略生成** —— 不代理流量、不执行被扫描的脚本。

## 许可证

Apache-2.0。宣传片基于 `awesome-opus5-5-videos` 语料库提示词改编，署名与来源见 [promo/PROMPT.md](promo/PROMPT.md)。
