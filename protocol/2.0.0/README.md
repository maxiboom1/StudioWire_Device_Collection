# StudioWire collection protocol · 2.0.0

[Overview](../../README.md) · [Vocabulary schema](catalog.schema.json) · [Collection schema](collection.schema.json) · [Compatibility](../../docs/releases.md)

## Documents and ownership

| Document | Purpose | Owner |
| --- | --- | --- |
| [Vocabulary](../../vocabulary/2.0.0/catalog.json) | Describes category, connector and frame-family keys | Collection |
| Preset | Describes supported product variants, hardware and direct I/O | Collection |
| Selection | Identifies a root and the chosen occupants of positions under that root | Engineer's temporary draft |

The schemas use JSON Schema 2020-12. Parse strict UTF-8 JSON, reject duplicate members and require the correct document type. Reject unknown fields, external references, executable content and unsupported features. Within a draft, match `entryId`, `revision`, `protocolVersion` and `catalogVersion` exactly between preset and selection. The reader pins the effective release separately. The version constants in these initial schemas describe the 2.0.0 baseline.

## Vocabulary

Keys are stable and case-sensitive. Names are display and project-matching values. Aliases are suggestions for explicit mapping. Each connector lists category keys. Optional `contactCount` describes physical contacts. It never creates ports or specifies how to wire them.

A category assignment allows a particular connector to be used for that category. It never establishes a cable route. Prefixes, local identifiers, type assignments and wiring policies remain under project control. Frame families govern compatibility of separately installed frame cards. Internal slot families describe the physical fit of a module within one device.

## Presets

A preset gives one product an identity, revision, manufacturer, suggested name and sub-name, primary category, product page, hardware revision and ordered `roots`. Each root points to a profile. Resolve data by key and use array order wherever physical order matters.

| Object | Meaning |
| --- | --- |
| `profiles` | A part's kind, model, layout, evidence and applicable variant or mounting details. An optional manufacturer overrides the entry's manufacturer. |
| `layouts` | Direct `io` groups and an ordered list of `positions` banks. Both arrays are explicit, even when empty. |
| Position bank | A name, ordered physical `keys` and the local `menu` to use for each position. Preserve leading zeros. Keys must be unique among siblings after trimming and case folding. |
| `menus` | A position kind, family, allowed profile IDs, evidence and optional per-owner limits. Products in `held` are unavailable. |
| `sources` and `review` | Public locations, document sections, revisions, access dates, checks and remaining questions. Owner approval is recorded outside the submission. |

Validate references and cycles across the entire graph, including unselected branches. A `device` owns its direct I/O and internal positions. A `slot` holds at most one `module`. A module can have both direct I/O and further positions. An `sfp` cage holds at most one `sfp` transceiver. It can expose several direct interfaces and cannot own child positions. The reader must cap nesting at 16 positions and bound the size of each expanded draft.

A chassis-specific name is just a label. A menu determines which hardware fits. The same physical part can have different profiles when host restrictions change its available I/O. A `frame_card` root requires a frameFamily and slotSpan and has no child positions. A reader must report a kind or constraint it cannot faithfully implement.

## Resolving a selection

1. Select exactly one root. A choice contains either a named `part` or a local `custom` definition. Its optional `fit` maps the direct physical keys of this owner to their choices. Choices under different owners are independent.
2. Read direct groups first, then positions by bank and key order. Create a position even if empty. For removable hardware, an absent key or null means empty. A fixed bank must have one named option. Omission installs that part once and explicit null is invalid.
3. Check options against the assigned menu and count `maxPerOwner` across positions sharing that menu under this owner. Reject incompatible occupants, orphan or stale keys and invalid descendants. Empty positions contribute zero ports and zero planned cables.
4. Permit local custom construction at every supported level. The reserved menus `custom-slot` and `custom-sfp` are for manual positions. They cannot be declared by contributors. Explicitly distinguish a local override from documented compatibility. Validate the resulting topology and project settings.
5. When changing a parent, show fitted descendants that would be lost. Preserve unaffected branches and keep the previous draft if the engineer cancels.

## Counting sockets and channels

Each group has a stable local `id`, display `name`, signal `functions`, category and connector keys, physical `quantity`, ordered `channels` and a label `pattern`. The direction vector describes **one** socket and includes one to 256 port directions. Set `connectionMode` to `direct` for one endpoint, or `breakout` for independently wired ports, including a single active port. Width cannot exceed known contacts. Optional `channelNames` supplies one unique, nonblank label per channel. Limit quantity to 4096 and a layout or resolved Device to 65,536 ports. Repeat it once per socket. Mixed directions produce a mixed summary. The connector and channel indices both start at one.

For two eight-channel connectors, port 9 belongs to connector 2, channel 1. A socket shared by several functions counts once. Signal rates and embedded streams add no sockets. Resolve mutually exclusive modes that affect physical topology before installation.

## Project boundary

Check only the selected branches against project settings. Reuse unique compatible matches. Present missing settings and compatible mappings for confirmation. Block unresolved conflicts, including the same connector name with conflicting contact counts. Keep existing wiring, numbering and local settings intact on failure or cancellation.

The installed result contains the actual equipment, physical positions, fitted modules and their I/O. Preserve a single device identity through every internal level. Keep selection choices, unselected parts, update state and evidence outside the project. Later collection revisions must leave installed hardware unchanged.

Optional artwork, thumbnails, documents, pinouts and connector regions need source references and redistribution rights. Check file hashes and socket identities. Pinouts require orientation and contact assignments. Regions use normalized coordinates within a specific image. No media is required for an entry to work offline.
