# agentsurface — 30 秒项目宣传片

把 agentsurface 的核心命题压缩成 30 秒：**一个 Agent 项目，究竟能做什么？**

用一次静态扫描，把 MCP 配置、工具快照、技能包、脚本、宿主权限编译成能力图谱，
再生成一份带解释的最小权限策略。全片为一个 1920×1080、60fps、30.0 秒的确定性
Canvas 动画，由单个 HTML 文件逐帧绘制。

## 产物

| 文件 | 说明 |
| --- | --- |
| `agentsurface-promo.mp4` | 成片，1920×1080 / 60fps / 30.0s / H.264，无音轨（静音可读） |
| `agentsurface-promo.html` | 自包含动画源文件；浏览器直接打开即可实时预览 |
| `poster.png` | 结尾定版帧 |
| `render.mjs` | 可复现的逐帧渲染脚本（Playwright） |
| `PROMPT.md` | 适配后的完整提示词与语料库来源 |

## 预览

```bash
# 直接打开，自动播放一遍后停留在定版帧
start "" agentsurface-promo.html

# 定格到指定秒数
start "" "agentsurface-promo.html?t=17.6"
```

`?t=` 参数适合检查任意单帧；`?render=1` 为逐帧渲染模式（不自动播放）。

## 重新渲染

依赖：Node.js、`playwright-core`、Playwright Chromium（或设置 `CHROMIUM_PATH`）、ffmpeg。

```bash
npm i playwright-core
node render.mjs            # 1800 帧 → ./frames
ffmpeg -framerate 60 -i frames/f_%05d.png -c:v libx264 -pix_fmt yuv420p \
       -crf 18 -preset slow -movflags +faststart agentsurface-promo.mp4
```

## 动画结构

| 时间 | 节拍 | 画面 |
| --- | --- | --- |
| 0–4.9s | Hook | 光标打出 `agentsurface scan ./agent`，信号进入项目节点 |
| 4.9–9.6s | Discover | 5 类产物卡片依次落位，扫描光束逐张读取，真实计数 5 / 9 / 13 / 4 |
| 9.6–15.3s | Graph | 组件收缩为芯片，10 类能力节点随信号环绕点亮，10 条 explicit/inferred 边绘制完成 |
| 15.3–20.3s | Risk | AS001（secrets.read × net.egress）与 AS002（fs.read × shell.exec）高亮连线，12 条规则栏定位 |
| 20.3–25.2s | Policy | 能力图谱折叠为 6 行 allow / ask / deny 策略卡，并投影为真实 `.claude/settings.json` |
| 25.2–30.0s | Payoff | 收束为张三节点图谱标记 + `agentsurface` 字标 + 静态 · 可解释 · 可门禁 |

全片遵循语料库的连续单镜头规则：一条青绿信号点依次充当输入光标、扫描头、图谱轨道脉冲、
风险连线脉冲、策略行标记，最后成为字标后的句点；没有硬切，没有粒子和装饰性辉光。

## 事实来源

画面中的数字与内容全部来自仓库内可验证的产物，未虚构指标：

- `examples/reports/acme-agent.json`：9 components、13 facts、4 findings、6 条 policy 决策；
- `examples/reports/acme-agent-graph.mmd`：10 条组件 → 能力边及其 confidence；
- `examples/reports/acme-agent-claude-settings.json`：Claude 投影的 allow / deny / x-agentsurface.ask；
- `README.mbt.md`：10 类能力、12 条规则、CLI 命令与退出码。

## 验证记录

- 逐帧渲染无浏览器控制台错误；首帧、末帧均有内容（非空帧）；
- 关键帧人工目检：0.3 / 4.3 / 6.0 / 9.7 / 12.6 / 17.6 / 22.4 / 25.4 / 25.9 / 29.0s；
- 检查项：中文与等宽字体均已加载、文本无溢出/裁切、风险连线不穿过节点、
  策略标记不遮挡文字、转场无硬切、结尾定版完整可读；
- 成片规格经 ffprobe 复核为 1920×1080、60fps、30.0s。

## 参考与许可

本片由 `awesome-opus5-5-videos` 语料库中的两条完整提示词改编：

- 主结构：@HowDevelop — TanStack AI developer-tool launch film（`howdevelop-733090`）
  https://x.com/HowDevelop/status/2103840883812733090
- 运动系统：@brainextends — Spotify single-stage motion graphics（`brainextends-606193`）
  https://x.com/brainextends/status/2103801834930606193

提示词版权归原作者，语料库为 MIT 许可。完整改编提示词见 `PROMPT.md`。
本片不含第三方素材、字体文件或音乐；字体使用系统字体（Segoe UI / Cascadia Mono）。
