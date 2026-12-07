# agentsurface × Awesome Opus 5.5 Videos — 提示词卡

## 参考来源

| 角色 | 语料条目 | 作者 | 原帖 |
| --- | --- | --- | --- |
| 主结构参考 | `howdevelop-733090` — 15s developer-tool launch film（TanStack AI） | @HowDevelop | https://x.com/HowDevelop/status/2103840883812733090 |
| 运动系统参考 | `brainextends-606193` — 18s single-stage continuous morph（Spotify） | @brainextends | https://x.com/brainextends/status/2103801834930606193 |

两条提示词均为 `remake: yes` 的完整提示词。本片保留了它们的节拍表结构、连续单镜头运动规则与反模板禁令；主题、文案、配色、事实全部替换为 agentsurface 的真实内容。

## 适配后的提示词（本片实际执行版本）

```text
<inputs>
Product: agentsurface — a MoonBit CLI that compiles an Agent project's MCP configs,
tool snapshots, SKILL.md packages, skill scripts and host permissions into a capability
graph, then emits an explainable least-privilege policy.
One message: one static scan answers "what can this agent actually read, write, reach,
and run as?" — with evidence and a CI gate.
Deliverable: exactly 30.0 seconds, 1920x1080, 60fps, one self-contained HTML file,
one canvas, one deterministic draw(t). No external assets.
</inputs>

<direction>
Dark technical stage: near-black graphite #0a1017 inside a rounded 1700x944 stage on
#04070b; text #e9f0f8; muted #8593a6; capability teal #35e0a8; ask amber #f0b54a;
deny/critical red #ff5d6e; graph blue #6fa8ff. Segoe UI for display, Cascadia Mono for
UI and code. Chinese narrative captions, English product UI — the real product language.
One through-line: a single teal signal dot is the typing cursor, the scanner head, the
orbiting graph pulse, the AS001 link pulse, the policy row marker, and finally the period
after the wordmark. Every scene grows out of the previous one; nothing hard-cuts.
</direction>

<structure>
0.0–4.9   Hook: a bare prompt cursor types `agentsurface scan ./agent`; the signal
          travels into a project node. Caption: 一个 Agent 项目，究竟能做什么？
4.9–9.6   Discover: five artifact cards dock in; a scan beam sweeps them; real counters
          5 / 9 / 13 / 4 resolve. Caption: 5 类异构产物，一次静态读完。
9.6–15.3  Graph: components collapse into chips; ten capability pills pop in around a
          ring as the signal orbits; ten real explicit/inferred edges draw. Caption:
          编译成一张能力图谱。
15.3–20.3 Risk: four nodes stay lit; AS001 (secrets.read × net.egress, critical) and
          AS002 (fs.read × shell.exec, high) draw as dashed links; the 12-rule rail
          pins both findings. Caption: 12 条项目级风险规则。
20.3–25.2 Policy: the graph folds into a six-row allow/ask/deny policy card beside the
          real .claude/settings.json projection. Caption: 生成可解释的最小权限策略。
25.2–30.0 Payoff: cards collapse to a closing line, the graph mark and wordmark rise
          letter by letter, tagline 静态 · 可解释 · 可门禁, command chips, CI gate
          line, and a final held frame.
</structure>

<motion>
Closed-form springs and smoothstep only; no elastic bounce. All morphs ≈0.8s on a
smooth in-out curve. Content enters after its container starts moving and leaves before
the next morph. Dashed graph edges and risk links animate their dash offset. The camera
is a 2.8% slow push-in with a small per-beat drift; captions ride the same camera.
</motion>

<rules>
One self-contained HTML file. One canvas. One deterministic draw(t); no timers, no CSS
transitions, no state carried between frames. Seeded randomness only. Real product
facts from examples/reports/acme-agent.json: 9 components, 13 facts, 4 findings,
AS001/AS002, the six policy rows and the Claude settings projection.
</rules>

<banned>
Hard cuts, bouncy easing, particle bursts, decorative glows, gradients on UI chrome,
placeholder UI, fake metrics, holds longer than 1s except the final wordmark, more than
one competing visual idea per beat, anything that reads like a SaaS template.
</banned>
```

## 与原始提示词的差异

- 15s → 30s；TanStack 的 6 段节拍表扩展为 agentsurface 的 6 段节拍表。
- 保留“每条转场都在演示一个功能，而不是换一张标题卡”的原则。
- 不使用 Remotion：按语料库的 HTML + canvas + 确定性 `draw(t)` 约定实现，便于逐帧录制。
- 删除原作者上下文（Studio1、TanStack 功能声明），替换为本仓库可验证的事实。
