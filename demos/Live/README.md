# SQLManiak — PowerShell 7.6 Live Demonstrations

30 autorskich demonstracji (5–7 minut), niezależnych od demos/Runtime i głównej numeracji faz kursu. Publiczne materiały, bez prywatnych notatek i kluczy ocen.

Status: Training Release 1.0 — READY FOR TRAINING; final standard smoke PASS on Windows LAB. Extended negative tests and full regression deferred; see release scope.

[Quick Start](QUICK-START.md) · [Training Tracks](TRAINING-TRACKS.md) · [Release Scope](acceptance/TRAINING-RELEASE.md) · [Katalog](DEMO-CATALOG.md) · [Przewodnik](INSTRUCTOR-GUIDE.md) · [Preflight](PREFLIGHT.md) · [Runner](RUNNER.md) · [SQL Guards](SQL-GUARDS.md) · [Optional modes](OPTIONAL-MODES.md)

```powershell
pwsh -NoProfile -File ./demos/Live/Invoke-Demo.ps1 -List
pwsh -NoProfile -File ./demos/Live/Invoke-Demo.ps1 -Preflight
pwsh -NoProfile -File ./demos/Live/Invoke-Demo.ps1 -Id 011
pwsh -NoProfile -File ./demos/Live/Test-Demos.ps1
```

Wymagania: PowerShell 7.6 lub nowszy zgodnie z #Requires; wybrane demonstracje Windows, Pester 5, ThreadJob lub SqlServer (tylko zatwierdzony lab). Brak automatycznej instalacji modułów. Demo 030 wymaga jawnego trybu SQL, zatwierdzenia LAB i endpointu; wykonanie grupy zawsze je pomija.

## Live Extensions

[Demo 031–032](Extensions/README.md): lokalne repozytorium skryptów i pełny cykl podpisywania Authenticode. Dodatkowe 14 min, poza zamrożonym katalogiem 001–030. Operator potwierdził wykonanie 031–032. [Real-World Administration & Incidents](Extensions/REAL-WORLD-TRACKS.md) — 20 kolejnych demo, 140 minut, smoke 20/20 PASS na 7d0d9d0; ponowny smoke na a2a5660: 20/20 PASS; tag v1.1.0-training opublikowany.
