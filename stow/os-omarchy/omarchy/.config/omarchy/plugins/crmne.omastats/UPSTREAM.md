# OmaStats snapshot

- Upstream: https://github.com/crmne/omastats
- Release: [`v1.9.2`](https://github.com/crmne/omastats/releases/tag/v1.9.2)
- Commit: `d64b11e3c8c651c03a4afccb2c682680e4276856`
- License: MIT; see `LICENSE`.

This is a Stow-managed snapshot so Omarchy plugin files remain reproducible
from this repository. The bundled x86-64 and ARM64 samplers are verified
against the upstream SHA-256 files in `bin/`; the source and Cargo lockfile are
retained in `sampler/`. Review upstream changes and update the version and
commit here when refreshing the snapshot.

The NOX shell profile enables CPU, memory, and CPU-temperature readouts. Its
bar settings disable the optional public-IP lookup.
