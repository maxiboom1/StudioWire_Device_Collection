# Proposing a Template

Use the [source layout](devices/README.md). Supply authoritative links, exact model, revision, access date and sections for each claim. Resolve mutually exclusive variants in separate layouts. Include every installed interface once. Record named slots and empty cages as positions. Describe fitted transceivers using external sockets supported by evidence. Leave unknowns for review. Do not guess an optical connector, direction or pinout from a signal name.

Use one physical key across layouts. DB25 with eight audio outputs uses quantity 1, breakout and eight output directions. For GPI and GPO provide ordered directions and corresponding port names. For serial use direct with one port. Include only assets cleared for public redistribution, a source and required attribution. Keep permission evidence and credentials private.

Run PowerShell 7.4 or newer from the root with `./tools/Test-Collection.ps1 -SelfTest -BaseCommit <base-sha>`. CI checks schemas, inventory, interface assignments, media hashes and history. The owner also checks every branch, project creation, maps, provenance, permissions and the complete distribution with StudioWire before release.
