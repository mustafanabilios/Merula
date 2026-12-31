# Barq inside Merula

These files come from https://github.com/mustafanabilios/Barq and are written by `scripts/sync_barq.sh`. Don't edit them here: the next
sync replaces the whole folder. Merula's own side of it is in `Host` next to this folder, and in `Sahra/Barq`.

- Commit: `f5cec108f9bbf0db3620856458e3384b62d76b78`
- Commit date: 2026-12-30

To bring in a newer Barq: `scripts/sync_barq.sh` (or `scripts/sync_barq.sh <branch, tag or commit>`), then the workflow `Barq in Merula`.
What the sync changes in Barq's files, and why, is written next to each change in `scripts/barq/port.py`.

Unchanged on purpose, so that Merula talks to Barq on iPhone and Android and to Tanzeel: `_barq._tcp`, the protocol version, port 47810,
`WireProtocol.swift` and the `barq://l?…` code.
