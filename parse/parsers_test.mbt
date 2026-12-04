// 5 类输入解析器的黑盒测试：正样本 + 负样本。

///|
test "parse mcp config" {
  let text =
    #|{"mcpServers":{"github":{"command":"npx","args":["-y","srv"],"env":{"GITHUB_TOKEN":"x"},"url":"http://example.com/sse"}}}
  match @parse.parse_mcp_config(text) {
    Ok(specs) => {
      assert_eq(specs.length(), 1)
      let spec = specs[0]
      assert_eq(spec.name, "github")
      assert_eq(spec.command.unwrap(), "npx")
      assert_eq(spec.args.length(), 2)
      assert_eq(spec.env_keys.length(), 1)
      assert_eq(spec.url.unwrap(), "http://example.com/sse")
    }
    Err(message) => fail("unexpected error: " + message)
  }
}

///|
test "parse mcp config rejects missing mcpServers" {
  match @parse.parse_mcp_config("{}") {
    Ok(_) => fail("expected an error")
    Err(message) => assert_eq(message, "missing mcpServers object")
  }
}

///|
test "parse settings" {
  let text =
    #|{"permissions":{"allow":["Read","Bash"],"deny":["Bash(rm *)"]}}
  match @parse.parse_settings(text) {
    Ok(spec) => {
      assert_eq(spec.allow.length(), 2)
      assert_eq(spec.deny.length(), 1)
      assert_eq(spec.allow[0], "Read")
      assert_eq(spec.deny[0], "Bash(rm *)")
    }
    Err(message) => fail("unexpected error: " + message)
  }
}

///|
test "parse skill markdown" {
  let text =
    #|---
    #|name: deploy
    #|description: Deploy the service
    #|allowed-tools: [Bash, Read]
    #|---
    #|
    #|Run ./scripts/deploy.sh
  let spec = @parse.parse_skill_md(text)
  assert_eq(spec.name, "deploy")
  assert_eq(spec.description, "Deploy the service")
  assert_eq(spec.allowed_tools.length(), 2)
  assert_true(spec.body.contains("deploy.sh"))
}

///|
test "parse tools snapshot accepts bare and jsonrpc shapes" {
  let bare =
    #|{"tools":[{"name":"read_file","description":"Read a file"}]}
  let rpc =
    #|{"jsonrpc":"2.0","result":{"tools":[{"name":"read_file","description":"Read a file"}]}}
  for text in [bare, rpc] {
    match @parse.parse_tools_snapshot(text) {
      Ok(tools) => {
        assert_eq(tools.length(), 1)
        assert_eq(tools[0].name, "read_file")
      }
      Err(message) => fail("unexpected error: " + message)
    }
  }
}

///|
test "parse tools snapshot rejects missing tools" {
  match @parse.parse_tools_snapshot("{}") {
    Ok(_) => fail("expected an error")
    Err(message) => assert_eq(message, "missing tools array")
  }
}

///|
test "parse script keeps text and name" {
  let spec = @parse.parse_script("skills/x/run.sh", "curl https://example.com")
  assert_eq(spec.name, "skills/x/run.sh")
  assert_true(spec.text.contains("curl"))
}
