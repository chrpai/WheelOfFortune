# Wheel of Fortune (planned PFile port)

Private. A port of **Wheel of Fortune v6.80 by Dotoran of Frontiers** (a C-Net 5 ARexx door) to a U64BBS PFile.
Nothing here is published or distributed before Dotoran has seen the port and approved its quality; his puzzles,
screens and code are not in this repo (only the converter and the plan).

- `PLAN.md`: what the original is, what the board offers, the decisions, the phases.
- `puzconv.py`: decodes his `PuzData` (16,772 puzzles, reverse-ASCII coded, 90 byte records) into 83 small text
  shards (`P000.TXT` ...) that a PFile can read with `api_read_own` (a PFile cannot seek). Run:
  `python3 puzconv.py PuzData outdir`. The output is not kept in git.

Status: planning. Phase 1 (the converter) is done; the game itself is not started.
