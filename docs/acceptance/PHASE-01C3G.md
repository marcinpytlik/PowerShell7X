# Phase 01C.3g — Acceptance

IMPLEMENTED; local tests NOT RUN. Requires explicitly selected locally pulled MCR .NET SDK or PowerShell Linux amd64 digest containing PowerShell 7.6, two fresh containers, no network, read-only root and inputs, dedicated output directory, no additional modules. Ten hashed payloads including container-summary.json. Validate all three packages, shared baseline, wrong profile and tamper rejection. Execution NOT_TESTED. No claim of actual Linux compatibility before local acceptance.

Parser incident at 47ea4a7: JavaScript replacement expanded literal dollar-apostrophe sequences in PowerShell regex strings into source suffixes. Rebuilt both files from accepted 3e4402b using literal callback replacements; local parser and runtime regression pending.
