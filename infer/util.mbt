// 推断层共用的小工具。全部是纯函数，便于单测。

///|
fn contains_any(text : String, needles : Array[String]) -> Bool {
  for needle in needles {
    if text.contains(needle) {
      return true
    }
  }
  false
}

///|
fn json_property_names(schema : Json) -> Array[String] {
  let names : Array[String] = []
  match schema {
    Object(obj) =>
      match obj.get("properties") {
        Some(Object(props)) =>
          for pair in props.iter() {
            let (name, _) = pair
            names.push(name)
          }
        _ => ()
      }
    _ => ()
  }
  names
}

///|
fn has_property(names : Array[String], candidates : Array[String]) -> Bool {
  for name in names {
    for candidate in candidates {
      if name.to_lower() == candidate {
        return true
      }
    }
  }
  false
}

///|
fn make_fact(
  component_id : String,
  capability : @model.Capability,
  confidence : @model.Confidence,
  evidence : String,
  source : String,
) -> @model.CapabilityFact {
  return { component_id, capability, confidence, evidence, source, }
}

///|
fn dedupe_facts(
  facts : Array[@model.CapabilityFact],
) -> Array[@model.CapabilityFact] {
  let seen : Map[String, Bool] = Map([])
  let result : Array[@model.CapabilityFact] = []
  for fact in facts {
    let key = fact.component_id + "|" + @model.capability_id(fact.capability)
    match seen.get(key) {
      Some(_) => ()
      None => {
        seen.set(key, true)
        result.push(fact)
      }
    }
  }
  result
}

///|
fn url_is_plain_http(url : String) -> Bool {
  match url.find("http://") {
    Some(index) => index == 0
    None => false
  }
}
