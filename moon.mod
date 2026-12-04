// Learn more about moon.mod configuration:
// https://docs.moonbitlang.com/en/latest/toolchain/moon/module.html

name = "ShunjunGu/agentsurface"

version = "0.1.0"

readme = "README.mbt.md"

repository = "https://github.com/ShunjunGu/agentsurface"

license = "Apache-2.0"

keywords = [
  "agent",
  "mcp",
  "security",
  "least-privilege",
  "policy",
  "audit",
  "capability",
]

// CLI 需要真实文件系统；库本身仍可编译到 wasm-gc。

preferred_target = "native"

description = "Compile an Agent project's MCP configs, tool snapshots, skills, scripts, and permissions into a capability graph and a least-privilege policy."

import {
  "moonbitlang/x@0.5.6",
}
