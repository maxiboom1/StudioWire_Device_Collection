# Contributing to the StudioWire Device Collection

Start with a focused issue. Describe what an engineer is trying to connect, the existing definition if any, and the change you propose. Separate what you observed on hardware from what a document states.

## Vocabulary changes

1. Find the relevant key in the [vocabulary](vocabulary/1.0.0/catalog.json). Look for an existing physical configuration before adding a synonym. Search names and aliases after trimming surrounding whitespace and ignoring case.
2. Copy the latest vocabulary to a new version directory under `vocabulary/`. The directory name and `catalogVersion` must agree. Keep previous snapshots unchanged. A new term, alias or permitted category pairing requires a minor version increment or a later compatible minor version.
3. Choose a stable lowercase key. A connector needs a name, an alias list, channels per physical socket and permitted category keys. A frame family describes an actual compatibility system. A shared vendor name alone does not establish fit.
4. Add public evidence to the pull request. Include document revision if known, page or section, access date, connector type, quantity and relevant physical constraints. Explain how you distinguished socket count from channel count.
5. Run the checks below. Open a pull request with its result, the proposed version, affected keys, evidence and unresolved questions. Mark uncertain information for review.

A different capacity needs a distinct definition and a distinguishable name. A project with one eight-channel socket must never be silently converted to eight single-channel sockets. New aliases must be unambiguous. An existing hold stays in force until the owner resolves it.

## Protocol changes

Discuss the use case first. Provide a small anonymized example of the fields involved, expected interpretation, failure behavior and compatibility with older readers. Preserve existing schemas at their versioned paths. Changes to the meaning of hardware, numbering or placement need explicit reader support and a compatibility plan.

## Hardware suggestions

During this draft stage, propose hardware in an issue. Include the exact order code, revision, public product page, published manual sections and an ordered list of physical sockets. Separate factory hardware, removable parts and mutually exclusive options. Highlight shared connectors, printed legends and unknowns. See [device review](devices/README.md).

Keep credentials, customer files, project exports, serial numbers, personal details and private installation photos out of public issues and commits. Link to public vendor sources. Do not upload copies of manuals or images without documented redistribution rights. Licensing and redistribution terms for collection content are pending owner review.

## Local checks

Use PowerShell 7.4 or later with Git. No StudioWire installation is needed.

```powershell
pwsh -NoProfile -File ./tools/Test-Collection.ps1 -SelfTest
```

To compare with a specific trusted commit available in this clone, pass its full Git hash. For a working copy based on the current local commit, use

```powershell
pwsh -NoProfile -File ./tools/Test-Collection.ps1 -BaseCommit (git rev-parse HEAD)
```

A validation error stops the check. Correct the input and rerun it. Passing the checks prepares a change for [owner review](docs/releases.md).
