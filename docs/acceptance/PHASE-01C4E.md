# Phase 01C.4e — Acceptance

IMPLEMENTED; local tests NOT RUN. Schema 2 collects actual child edition, version, OS and architecture bitness; 18 local scenarios per profile. Linux runs in pinned Docker image with restricted mounts, network none, read-only root. Validator checks complete scenario identity, current input hashes, worker identity, JSON/CSV consistency, distinct runs and five negative cases. Expected 54 PASS, 15 BLOCKED, 3 SKIPPED. Dedicated platform-lab cases remain deferred.
