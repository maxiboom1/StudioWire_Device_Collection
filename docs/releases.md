# Versions, review and release policy

**Current status — draft source only.** No production signing key, signed manifest or installable package is distributed here. The repository checks run independently of StudioWire. They do not approve entries or publish releases.

## Version boundaries

| Identifier | Changes when |
| --- | --- |
| Protocol version | Document structure or interpretation changes |
| Vocabulary version | A category, connector, assignment, alias or frame family changes |
| Entry ID and revision | The hardware definition, evidence or assets for one product change |
| Release ID and digest | A specific set of reviewed versions is packaged |

Keep earlier versions addressable. Compare numeric major, minor and patch components. Within one major version, reserve patches for corrections that preserve engineering meaning and minor increments for compatible additions. Never recycle a key. Preserve existing matches, assignments and capabilities. A different topology needs a new key. A breaking change requires a separate major version with continuing support for the old line.

## What runs today

The [draft checker](../tools/Test-Collection.ps1) validates each vocabulary snapshot against the 1.0.0 field structure, binding the version constant to its directory for compatibility previews only. It checks references, names, alias collisions and holds. It compares successive snapshots for additive changes and checks a valid and invalid selection against the collection schema. With a base commit it also checks that existing versioned data and schemas have not been changed or removed.

The checker supports the initial protocol and vocabulary major line. A new protocol requires explicit validator and reader support. Full preset replay, physical verification, signed release validation and trusted owner decisions remain separate requirements for distribution.

## Requirements for a production release

1. Validate the proposed versions against all supported baselines. Replay older presets in representative configurations. Confirm unchanged ordering, capacities, directions, label behavior, ownership and project requirements. Show the owner a reviewable diff and any unresolved facts.
2. Bind each owner decision to the exact vocabulary, protocol or device revision and its relevant dependencies. Recheck the reviewed digests before packaging. An unrelated additive term must leave existing device approvals intact. Changed evidence or content requires renewed review.
3. Build an immutable package with a signed manifest. Identify versions, capabilities, paths, sizes, file hashes, dependencies and the approved entry revisions. Exclude unresolved or unapproved entries. Validate the package separately from the working tree.
4. Publish only after the owner approves distribution. Verify authenticity against trusted material held independently of downloaded content. Applications stage and validate a complete snapshot before activation and retain the previous working snapshot for recovery.

An older preset retains its declared dependency. A reader can satisfy it from a newer snapshot only when compatibility with that baseline has been established. Loading a new connector should require data alone. A new protocol behavior requires a reader that understands it. When an update fails or requires an unsupported capability, continue using the working offline snapshot.
