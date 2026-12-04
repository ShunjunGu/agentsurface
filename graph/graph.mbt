// 能力图谱：组件 -> 能力的有向图。
// 图谱只由 Report 中的 components + facts 推导，不引入新的判断。

///|
pub(all) struct GraphNode {
  id : String
  kind : String
  label : String
}

///|
pub(all) struct GraphEdge {
  from : String
  to : String
  label : String
}

///|
pub(all) struct CapabilityGraph {
  nodes : Array[GraphNode]
  edges : Array[GraphEdge]
}

///|
fn mermaid_id(raw : String) -> String {
  raw
  .replace_all(old=":", new="_")
  .replace_all(old=".", new="_")
  .replace_all(old="/", new="_")
  .replace_all(old="-", new="_")
  .replace_all(old=" ", new="_")
}

///|
fn mermaid_label(raw : String) -> String {
  raw.replace_all(old="\"", new="#quot;")
}

///|
fn edge_key(edge : GraphEdge) -> String {
  edge.from + "->" + edge.to
}

///|
pub fn build(report : @model.Report) -> CapabilityGraph {
  let nodes : Array[GraphNode] = []
  let edges : Array[GraphEdge] = []
  let seen_nodes : Map[String, Bool] = Map([])
  let seen_edges : Map[String, Bool] = Map([])

  for component in report.components {
    let node_id = "c:" + component.id
    if seen_nodes.get(node_id) is None {
      seen_nodes.set(node_id, true)
      nodes.push({
        id: node_id,
        kind: @model.component_kind_id(component.kind),
        label: component.id,
      })
    }
  }

  for fact in report.facts {
    let cap_id = @model.capability_id(fact.capability)
    let node_id = "cap:" + cap_id
    if seen_nodes.get(node_id) is None {
      seen_nodes.set(node_id, true)
      nodes.push({ id: node_id, kind: "capability", label: cap_id, })
    }
    let from = "c:" + fact.component_id
    let edge = {
      from,
      to: node_id,
      label: @model.confidence_id(fact.confidence),
    }
    let key = edge_key(edge)
    if seen_edges.get(key) is None {
      seen_edges.set(key, true)
      edges.push(edge)
    }
  }
  return { nodes, edges, }
}

///|
pub fn render_mermaid(graph : CapabilityGraph) -> String {
  let buffer = StringBuilder()
  buffer.write_string("graph LR\n")
  buffer.write_string("  subgraph components\n")
  for node in graph.nodes {
    if node.kind != "capability" {
      buffer.write_string("    ")
      buffer.write_string(mermaid_id(node.id))
      buffer.write_string("[\"")
      buffer.write_string(mermaid_label(node.label))
      buffer.write_string("\"]\n")
    }
  }
  buffer.write_string("  end\n")
  buffer.write_string("  subgraph capabilities\n")
  for node in graph.nodes {
    if node.kind == "capability" {
      buffer.write_string("    ")
      buffer.write_string(mermaid_id(node.id))
      buffer.write_string("([\"")
      buffer.write_string(mermaid_label(node.label))
      buffer.write_string("\"])\n")
    }
  }
  buffer.write_string("  end\n")
  for edge in graph.edges {
    buffer.write_string("  ")
    buffer.write_string(mermaid_id(edge.from))
    buffer.write_string(" -->|")
    buffer.write_string(edge.label)
    buffer.write_string("| ")
    buffer.write_string(mermaid_id(edge.to))
    buffer.write_string("\n")
  }
  buffer.to_string()
}

///|
pub fn render_json(graph : CapabilityGraph) -> String {
  let node_array : Array[Json] = []
  for node in graph.nodes {
    node_array.push(
      Json::object(
        Map([
          ("id", Json::string(node.id)),
          ("kind", Json::string(node.kind)),
          ("label", Json::string(node.label)),
        ]),
      ),
    )
  }
  let edge_array : Array[Json] = []
  for edge in graph.edges {
    edge_array.push(
      Json::object(
        Map([
          ("from", Json::string(edge.from)),
          ("to", Json::string(edge.to)),
          ("label", Json::string(edge.label)),
        ]),
      ),
    )
  }
  let root = Json::object(
    Map([
      ("schema", Json::string("agentsurface.graph.v1")),
      ("nodes", Json::array(node_array)),
      ("edges", Json::array(edge_array)),
    ]),
  )
  root.stringify(indent=2)
}
