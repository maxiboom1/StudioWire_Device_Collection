# Device definitions

**No devices have been released.** The directory is reserved for reviewed definitions. Submit suggestions through issues during the draft stage.

## Planned layout

Each product has one stable entry ID. A revision contains a preset, evidence references and any permitted supporting material. Keep revisions separate under `devices/<entry-id>/<revision>/preset.json`. A release manifest will identify exactly which revisions an application may install.

A selectable family can have several chassis, different fitted boards and nested transceivers in one entry. The [protocol](../protocol/1.0.0/README.md) describes the difference between a product definition and an engineer's selection.

## Review before inclusion

- Identify the exact model, hardware revision, mounting, fixed and optional parts.
- Trace each interface, connector type, quantity, direction, shared use and restriction to a source. Record any physical inspection separately.
- Verify every referenced vocabulary key. Exercise empty, populated, mixed, restricted and invalid configurations.
- Confirm independent expected counts and ownership after saving and reopening in a supported reader. Report missing project settings and any possible loss of information.
- Resolve conflicting evidence, record intended distribution rights and obtain the owner's decision for the exact revision.

A directory, pull request, successful check or example file alone conveys no release approval.
