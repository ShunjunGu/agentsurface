// 可执行入口：只做命令分发，所有逻辑在库包。

///|
fn main {
  let args = @env.args()
  if args.length() < 2 {
    @lib.print_usage()
    return
  }
  let command = args[1]
  if command == "version" || command == "--version" || command == "-v" {
    println("agentsurface " + @lib.version())
  } else if command == "rules" {
    @lib.print_rules()
  } else if command == "scan" {
    @lib.run_scan(args[2:])
  } else if command == "graph" {
    @lib.run_graph(args[2:])
  } else if command == "policy" {
    @lib.run_policy(args[2:])
  } else {
    println("agentsurface: unknown command: " + command)
    @lib.print_usage()
  }
}
