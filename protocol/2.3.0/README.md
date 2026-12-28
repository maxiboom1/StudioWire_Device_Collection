# StudioWire Device Collection protocol 2.3.0

StudioWire IO 0.9.35 and later extend [2.2.0](../2.2.0/README.md) with an optional ordered preset property `documentationLinks`. Each entry has exactly two required strings, `name` (nonblank, single line) and `url` (absolute HTTPS without credentials, whitespace, backslashes or control characters). Preserve spelling, query, escaping and fragment. Reject repeated identical URLs. Technical sources, assets, product and checks remain independently required where applicable. Do not fetch URLs during validation.

An empty array suppresses all suggested links. With no field, display the product and distinct applicable manuals, specifications and support resources, grouping page fragments of a manual. Store a curated list only on a real edit. Local edits belong to the Device references. Link count policy for generation is independent of the contract.

Use this protocol for any explicit list, including an empty list. Keep the same version on selections, including Custom. All grouped Breakout and visibility rules still apply. Bind the declared catalog independently. Retaining any 2.3.0 entry requires `breakout-sub-io`, `io-visibility-defaults` and `device-documentation-links` in order. Retain all prior contracts and refuse unsupported releases before activation.
