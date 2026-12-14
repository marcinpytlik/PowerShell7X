# SQLManiak — PowerShell 7.6 Live Demonstrations

30 autorskich demonstracji (5–7 minut), niezależnych od demos/Runtime i głównej numeracji faz kursu. Publiczne materiały, bez prywatnych notatek i kluczy ocen.

Status: rozwój Instructor Edition; 30 demonstracji z dokumentacją instruktorską, LD-03G.3B oczekuje na lokalną akceptację opcjonalnych trybów; przyczyny negatywnych testów SQL do potwierdzenia w LD-03G.3C. Wcześniejsze testy wykonawcze nie zastępują regresji nowego runnera.

[Katalog](DEMO-CATALOG.md) · [Przewodnik](INSTRUCTOR-GUIDE.md) · [Preflight](PREFLIGHT.md) · [Runner](RUNNER.md) · [SQL Guards](SQL-GUARDS.md) · [Optional modes](OPTIONAL-MODES.md)

```powershell
pwsh -NoProfile -File ./demos/Live/Invoke-Demo.ps1 -List
pwsh -NoProfile -File ./demos/Live/Invoke-Demo.ps1 -Preflight
pwsh -NoProfile -File ./demos/Live/Invoke-Demo.ps1 -Id 011
pwsh -NoProfile -File ./demos/Live/Test-Demos.ps1
```

Wymagania: PowerShell 7.6 lub nowszy zgodnie z #Requires; wybrane demonstracje Windows, Pester 5, ThreadJob lub SqlServer (tylko zatwierdzony lab). Brak automatycznej instalacji modułów. Demo 030 wymaga jawnego trybu SQL, zatwierdzenia LAB i endpointu; wykonanie grupy zawsze je pomija.
