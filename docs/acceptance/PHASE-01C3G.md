# Phase 01C.3g — Acceptance

IMPLEMENTED; local tests NOT RUN. Requires explicitly selected locally pulled MCR .NET SDK or PowerShell Linux amd64 digest containing PowerShell 7.6, two fresh containers, no network, read-only root and inputs, dedicated output directory, no additional modules. Ten hashed payloads including container-summary.json. Validate all three packages, shared baseline, wrong profile and tamper rejection. Execution NOT_TESTED. No claim of actual Linux compatibility before local acceptance.

Parser incident at 47ea4a7: JavaScript replacement expanded literal dollar-apostrophe sequences in PowerShell regex strings into source suffixes. Rebuilt both files from accepted 3e4402b using literal callback replacements; local parser and runtime regression pending.

Parser incident resolved locally on c0b4079: both files parsed, full regression passed twice and historical Windows package validation passed. Docker preflight passed with PowerShell 7.6.11 on Ubuntu 24.04.5 LTS, linux/amd64, SDK image digest sha256:aff8e56307cc2389d1b07d60a2d9512402361d445be6e24630e1edf89ae50bcd. Collection blocked by multiple Docker CLI paths returned from Get-Command docker. Fix: explicit docker.exe application, first PATH match, scalar path and existence check; local collection pending.
