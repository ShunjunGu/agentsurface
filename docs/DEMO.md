# 一分钟演示脚本

## 0. 构建

```bash
moon build --target native
BIN=./_build/native/debug/build/cmd/main/main.exe
```

Windows 下 `BIN` 为 `_build/native/debug/build/cmd/main/main.exe`。

## 1. 讲一句定位（10 秒）

> agentsurface 把一个 Agent 项目的 MCP 配置、工具快照、技能包、脚本和权限设置，编译成一张能力图谱和一份最小权限策略。

## 2. 扫描一个真实形态的项目（20 秒）

```bash
$BIN scan examples/acme-agent
```

看点：

- `mcp:github`：`GITHUB_PERSONAL_ACCESS_TOKEN` + 远程端点 → **AS001 Critical**（凭据外传路径）；
- `skill:release`：`Read` + `Bash` → **AS002 High**（读文件 + 执行命令）；
- `script:release.sh`：`$RELEASE_TOKEN` + `curl` → **AS001 Critical**；
- 每条 finding 都有 `evidence` 与 `fix`，每条能力事实都标了 `explicit/inferred/unknown`。

## 3. 看能力图谱（10 秒）

```bash
$BIN graph examples/acme-agent
```

输出 Mermaid：组件在左，能力在右，边上的 `explicit/inferred` 就是证据强度。

## 4. 生成最小权限策略（15 秒）

```bash
$BIN policy examples/acme-agent --format claude
```

输出 `permissions.allow` / `permissions.deny`；`ask` 放在 `x-agentsurface.ask`，因为 Claude settings 没有 ask 语义。

## 5. 演示 CI 门禁（5 秒）

```bash
$BIN scan examples/acme-agent --fail-on high; echo $?   # 1
$BIN scan fixtures/benign-agent --fail-on high; echo $? # 0
$BIN scan does-not-exist; echo $?                       # 2
```

## 6. 收尾一句

> 它不是运行时网关，也不是单格式扫描器：它在部署前回答「这个 Agent 到底能做什么、应该允许什么」，并给出可执行的策略文件。
