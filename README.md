# StudioWire Device Collection

Shared equipment definitions for broadcast engineers working in StudioWire. This repository maintains the vocabulary that describes connectors and the protocol that describes how hardware fits together.

**Draft 1.0.0 · No device presets or installable releases are published yet.** The files here support review and implementation. Changes on the default branch never update an engineer's project.

## Start here

| If you want to… | Open |
| --- | --- |
| Understand a device, module or transceiver | [Device definition protocol](protocol/1.0.0/README.md) |
| Look up a connector, category or frame family | [Shared vocabulary](vocabulary/1.0.0/catalog.json) |
| Check the JSON format | [Vocabulary schema](protocol/1.0.0/catalog.schema.json) · [Preset and selection schema](protocol/1.0.0/collection.schema.json) |
| Propose a correction or addition | [Contributing](CONTRIBUTING.md) |
| Understand compatibility and approval | [Versions and releases](docs/releases.md) |

## How the pieces fit together

An engineer selects a product and fits hardware into the available positions. A board can provide its own connectors, additional module positions and transceiver cages. A fitted transceiver can add several physical I/O connections. Empty positions add none.

A preset describes the choices. StudioWire presents them and resolves the selected hardware against the project's settings. The project keeps the installed equipment and its wiring. It can reopen offline without consulting the collection.

## Run the draft checks

From this repository's root with PowerShell 7.4 or later, run

```powershell
pwsh -NoProfile -File ./tools/Test-Collection.ps1 -SelfTest
```

The [checks](tools/Test-Collection.ps1) validate vocabulary structure, references, aliases and additive compatibility. They also exercise the selection schema. The [workflow](.github/workflows/validate.yml) runs on pushes and pull requests with read-only repository access. It has no publishing step.

## Review status

The collection owner must review each vocabulary version, protocol version and device revision before distribution. The [device directory](devices/README.md) describes where future reviewed entries belong. For now, use issues for hardware proposals and link to public evidence. Keep customer projects and vendor artwork out of submissions.
