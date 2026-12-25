# StudioWire Device Collection protocol 2.2.0

This dialect extends [2.1.0](../2.1.0/README.md) for StudioWire IO 0.9.31 and later. It adds one optional Boolean, `hiddenByDefault`, to physical interface definitions in `layouts.<layoutId>.io[]`. Omission and `false` mean visible. Use `true` to suggest hiding the entire group on new Devices. The field is forbidden on Custom hardware, individual sockets, sub-I/O and channels.

A group belongs to its layout and stable interface ID. The same default applies across variants, positions, repeated connectors and all branches. Resolve the physical owner path for each fitted instance. Apply once on successful creation as a local display preference. Keep all hardware, checks, wiring, references, totals and numbering intact. Engineers can change visibility independently on each Device. Never reapply on open, update or rollback.

For new definitions use 2.0.0 for ordinary Direct and flat Breakout, 2.1.0 for grouped Breakout and 2.2.0 whenever the field occurs, even with a false value or only in optional hardware. A 2.2.0 selection always stays at 2.2.0, including grouped Custom choices. The catalog schema copy describes vocabulary 2.2.0. Bind the exact declared inventory independently. This change needs no new terms.

Preserve all earlier contracts. A signed release retaining any 2.2.0 entry requires the grouped reader capability `breakout-sub-io` followed by `io-visibility-defaults`. An unsupported reader must refuse the entire release before activation and retain its verified installation.
