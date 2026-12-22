# StudioWire Device Collection protocol 2.1.0

This version extends [2.0.0](../2.0.0/README.md) with **breakout-sub-io**. It requires StudioWire IO 0.9.26 or later. Use protocol 2.0.0 for ordinary Direct and flat Breakout definitions. Keep the declared vocabulary independent. Match the preset and selection by exact entry ID, revision, protocol and inventory. A selection that adds grouped Custom I/O to a 2.0 preset must declare 2.1.0 for the selection only. Keep the original preset and inventory unchanged. Check every alternative and Custom layout before expansion.

## Grouped Breakout

Keep the physical row's id, name, connector, quantity, pattern, functions and optional legend and sources. Set connectionMode to breakout. Replace category, channels and channelNames with subIoGroups, an ordered, nonempty array. Each closed record has a stable local id, name, category and nonempty channels of input, output or bidirectional. Optional channelNames supplies one unique nonblank name per port in the group. Use at most 512 characters per name. No nesting or contact assignments. Each category must permit the connector in the declared vocabulary. Multiple groups may use the same category.

Enumerate sockets, then groups, then ports. A socket has at most 256 ports and cannot exceed its known contact count. Quantity is 1 to 4096. All selected hardware together stays within 65,536 ports, 4096 interfaces and 4096 positions. Regions and documentation keep the physical row and one-based socket index. Wiring permissions and numbering belong to the project.

The catalog schema copy describes vocabulary 2.1.0. For another compatible inventory bind its exact catalogVersion and verify its retained history. This protocol adds no terms. Ship both protocol folders for mixed history. Preserve historical bytes and include the breakout-sub-io capability for a distribution requiring the grouped reader.

## Compatibility

| Definition | Preset protocol | Compatible inventories | Selection protocol |
| --- | --- | --- | --- |
| Direct or flat Breakout | 2.0.0 | 2.0.0, 2.1.0 or verified additive 2.x | Same as preset unless Custom introduces groups |
| Includes groups in any layout | 2.1.0 | 2.0.0, 2.1.0 or verified additive 2.x | 2.1.0 |

Validate against the **declared** inventory, then replay against the verified effective inventory. Never infer compatibility from a version number alone. Reject unsupported dialects before installation. Retain the active installation on failure.

A grouped row may appear under any owner that accepts Breakout. Use the same lowercase identifier syntax as an interface. Reordering the groups changes display order. Keep IDs across edits. Removing an ID ends that group's identity. A name, hardware label, pin table or document cannot transfer an endpoint or authorize a connection.

~~~json
{
  "id": "production", "name": "Production", "connector": "db25",
  "connectionMode": "breakout", "quantity": 1, "pattern": "{I/O NAME}-{0}",
  "functions": ["Audio and controls"],
  "subIoGroups": [
    {"id":"audio","name":"Audio","category":"audio","channels":["output","output","output","output"]},
    {"id":"gpio","name":"GPIO","category":"control","channels":["input","input","input","input"]}
  ]
}
~~~
