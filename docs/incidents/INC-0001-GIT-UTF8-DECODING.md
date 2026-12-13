# INC-0001 — Git UTF-8 decoding

2026-12-13, Windows PowerShell host pwsh 7.6.11, console CP437, OutputEncoding UTF-8. Historical scan: 2358 candidates, 13 diagnostics in six files. Controlled A/B with absolute output paths: CP437 13, UTF-8 1; only M09 answer key line 156 column 31 RedirectionNotSupported remains (documentation placeholder). 12 diagnostics were decoding-induced. First A/B attempt failed because relative output directory creation used .NET working directory, whereas Set-Content used PowerShell location; counts from missing JSON were invalid. Correction: common process byte reader, strict UTF-8 and provider-resolved paths. Local regression pending. Historical reports remain in phase-01c1 and phase-01c1a; new outputs use phase-01c1b.

## Mixed encoding follow-up
Commit 36c375c correctly rejected two non-UTF-8 blobs. Local audit 95 text files: 93 valid UTF-8, 2 invalid. Both verified with CP1252 strict round-trip and zero AST errors (328 and 751 bytes). Explicit SHA/path/size exceptions added; no generic fallback. Incident remains open pending regression.

## Closure — RESOLVED
Local test on b1e7eaa: CP437, CP852, CP65001 identical reports, 2350 candidates, 1183 normalized groups, one documentation placeholder; invalid UTF-8 and changed SHA rejected. Phase 01C.1b PASS. Encoding incident closed; runtime compatibility not tested.
