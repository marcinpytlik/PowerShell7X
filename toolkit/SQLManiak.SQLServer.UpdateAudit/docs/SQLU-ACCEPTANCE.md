# SQLU-01–07 — offline acceptance & integration gate

0.1.0 Preview; do not treat as production-approved. Full offline regression Test-SQLU.ps1, no provider import or calls, no registry reads, no SQL service, no cluster. Fixed SQL SELECT and read-only registry syntax reviewed by AST guard. Synthetic FCI missing node, exact allowlist with larger unapproved build, local AG visibility and identity mismatch, snapshot digests, HTML/CSV/JSON, WhatIf, no overwrite. Windows CI uses pinned checkout, no external PowerShell modules needed for tests.

## Controlled integration, once on authorized infrastructure

1. Confirm exact Git revision, PS Core version and local test PASS. Confirm SqlServer v22+ installed and approved; no auto installation.
2. On collector, test one authorized SQL endpoint with trusted cert. Compare ProductVersion, ProductLevel/UpdateLevel, physical node and server identity to known independent SQL read. Default SQL audit does not read AG until opted in.
3. On each authorized physical node collect local registry, compare selected SQL/OLAP records to installed component evidence. Preserve unknown; do not start passive service or force failover. Copy snapshots via existing controlled path; FCI compare declared nodes.
4. Collect small batch, evaluate only external approved baseline; verify errors and missing inventory retain Unknown.
5. Export locally HTML/CSV/JSON, inspect content and no actual infrastructure data publication. Compare two snapshots of comparable scope; do not stage update merely to demonstrate difference.
6. Optional AG read only with existing correct DMV permissions; no rights changes. Confirm local visible roles separately from health.
7. Report status only. Live integration NOT RUN at packaging; no proof of actual patch install, full binary/component inventory, real patch cycle, current catalog or production baseline readiness. No automated TLS downgrade, credential storage, patch installation or failover.

Detailed examples and limitations in README.
