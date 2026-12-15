# SQLManiak.SPN.Audit — SPN-02

Status: SPN-01 VERIFIED; SPN-02 offline VERIFIED (PowerShell 7.6.11 / Windows), pozytywny odczyt live istniejącego konta PBIRS potwierdzony przez operatora. Negatywne testy live i pozostałe typy kont pozostają do weryfikacji laboratoryjnej SPN-06. Wersja 0.2.0, PowerShell 7.6+ Core.

Moduł samodzielny w toolkit. Fundament i tryb offline nie wymagają AD ani instalowania modułów. Tryb live wymaga Windows, RSAT ActiveDirectory i prawa odczytu wskazanych obiektów. Używa aktualnego kontekstu Windows. Żadnych zmian AD ani automatycznych napraw.

## Offline

```powershell
Import-Module ./toolkit/SQLManiak.SPN.Audit/SQLManiak.SPN.Audit.psd1
$examples = Get-Content ./toolkit/SQLManiak.SPN.Audit/Tests/Fixtures/inventory-cases.json -Raw | ConvertFrom-Json
$inventory = @($examples | Get-SqlManiakSpnInventory)
$inventory | Get-SqlManiakDelegationState
$inventory | Get-SqlManiakSpnDuplicate
```

Oczekiwany jeden kandydat duplikatu między dwoma właścicielami. Przypadek bez GUID ma status Partial, puste lub nieodczytane atrybuty nie dowodzą braku konfiguracji.

## Live — tylko wskazane konta i zatwierdzony zakres

```powershell
# Zastąp wartości fikcyjne rzeczywistymi, autoryzowanymi danymi.
$inventory = @(Get-SqlManiakSpnInventory `
    -Account 'svc-pbirs','SQL-TRAINING$' `
    -Server 'dc.example.test' `
    -SearchBase 'DC=example,DC=test')

$inventory | Select-Object SamAccountName, ObjectGuid, ReadStatus, SpnReadStatus
$inventory[0].Spns | Format-Table
$inventory | Get-SqlManiakDelegationState
$inventory | Get-SqlManiakSpnDuplicate
```

Account to dokładny sAMAccountName (bez domeny; gMSA/komputer z końcowym $). Server to wskazany DC (nie GC/alias), SearchBase to jawny DN domeny lub OU. Brak widocznego wyniku nie dowodzi nieistnienia konta. Porównanie duplikatów jest ograniczone do przekazanych snapshotów, nie jest skanem domeny/lasu. RBCD oznacza obecność deskryptora na wskazanym obiekcie docelowym, bez oceny ACL. Wyniki widoczne w sesji mogą zawierać dane infrastruktury — nie publikować ich w repo.

## Testy offline

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN02.ps1
```

Skrypt uruchamia również regresję SPN-01. Pester i PSScriptAnalyzer pozostają w planie SPN-06. Cleanup: opcjonalny `Remove-Module SQLManiak.SPN.Audit` w swojej sesji.

[Architektura SPN-01](docs/ARCHITECTURE.md) | [Kontrakt SPN-02](docs/SPN-02-CONTRACT.md) | [Bramka SPN-02](docs/SPN-02-ACCEPTANCE.md) | [Issue #9](https://github.com/marcinpytlik/PowerShell7X/issues/9)
