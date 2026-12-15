# SQLManiak.SPN.Audit — SPN-01

Status: VERIFIED (fundament SPN-01; PowerShell 7.6.11 / Windows, 19 fixtures, manifest, exports, pipeline PASS). Szczegóły w bramce akceptacji.

Moduł PowerShell 7.6+ (Core), samodzielny w toolkit. Fundament jest wieloplatformowy i nie wymaga RSAT, AD, DNS ani dodatkowych modułów. Przyszłe adaptery AD mają osobne wymagania Windows i uprawnień odczytu. Brak poświadczeń, zmian AD i napraw automatycznych.

## Uruchomienie offline

```powershell
Import-Module ./toolkit/SQLManiak.SPN.Audit/SQLManiak.SPN.Audit.psd1
'HTTP/pbirs.example.test',
'MSSQLSvc/sql-fci.example.test:1520',
'MSSQLSvc/sql.example.test:TRAINING' |
    ConvertFrom-SqlManiakSpn
```

Oczekiwane: trzy obiekty o ParseStatus=Parsed, z zachowaniem RawSpn; port 1520 tylko w drugim obiekcie. Przypadek negatywny: HTTP/host: daje Unsupported. Nie przesyłaj wyników z produkcji do repo. Cleanup: opcjonalnie `Remove-Module SQLManiak.SPN.Audit` w swojej sesji.

## Walidacja

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN01.ps1
```

Test bez sieci, bez Pester (nie wymaga instalacji). Pester i PSScriptAnalyzer zaplanowano w SPN-06. Nie używać jako gotowego audytu infrastruktury; SPN-02 doda adaptery.

[Kontrakt i architektura](docs/ARCHITECTURE.md) | [Bramka SPN-01](docs/SPN-01-ACCEPTANCE.md) | [Issue #9](https://github.com/marcinpytlik/PowerShell7X/issues/9)
