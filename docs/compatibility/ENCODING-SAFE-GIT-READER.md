# Phase 01C.1b — Encoding-safe reader

Git cat-file stdout is read as bytes via ProcessStartInfo and decoded using UTF8Encoding(false,true). Invalid UTF-8 fails closed. Optional BOM stripped; split lines retain source numbering. No global encoding change during normal scans. Relative paths resolved against PowerShell location. Tests temporarily change console encoding and restore it. Known placeholder classified narrowly by path, line and ErrorId. Symbolic AST aliases ? and % now retained; counts may differ from historical reports. No upstream code executed.

New defaults: artifacts/phase-01c1b/command-inventory.json, parser-diagnostics.json, normalized-inventory.json. Regenerate raw before normalization. Historical folders untouched. Same-host determinism only, not a cross-version parser guarantee. See [incident](../incidents/INC-0001-GIT-UTF8-DECODING.md) and [acceptance](../acceptance/PHASE-01C1B.md).
