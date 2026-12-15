# SQLManiak.SPN.Audit — SPN-03

Status: SPN-01 VERIFIED; SPN-02 offline VERIFIED (PowerShell 7.6.11 / Windows), pozytywny odczyt live istniejącego konta PBIRS potwierdzony przez operatora. Negatywne testy live i pozostałe typy kont pozostają do weryfikacji laboratoryjnej SPN-06. SPN-03 offline VERIFIED (PowerShell 7.6.11 / Windows), pozytywne próby DNS/ADComputer/TCP potwierdzone przez operatora. Negatywne scenariusze dostawców i pozostałe topologie: SPN-06. Wersja 0.3.0, PowerShell 7.6+ Core.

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

## SPN-03 — jawne obserwacje infrastruktury

Bez `-Live` funkcje zwracają NotRequested, nie kontaktują się z siecią.

```powershell
Resolve-SqlManiakSpnHost -HostName 'pbirs.example.test'
Get-SqlManiakSpnComputer -HostName 'pbirs.example.test'
Test-SqlManiakSpnEndpoint -HostName 'sql-fci.example.test' -IPAddress '192.0.2.30' -Port 1520
```

Próby live (wyłącznie zatwierdzone cele): DNS Windows DnsClient, AD Windows RSAT, TCP pojedynczy jawny literal IP i port. Przed uruchomieniem podmień fikcyjne dane; nie wykonuj automatycznie na wszystkich SPN.

```powershell
$observations = @(
    Resolve-SqlManiakSpnHost -HostName 'sql-fci.example.test' -Live
    Get-SqlManiakSpnComputer -HostName 'sql-fci.example.test' -Server 'dc.example.test' -SearchBase 'DC=example,DC=test' -Live
    # IP i port zatwierdzone niezależnie przez operatora:
    Test-SqlManiakSpnEndpoint -HostName 'sql-fci.example.test' -IPAddress '192.0.2.30' -Port 1520 -Live
)
$inventory | Get-SqlManiakSpnEvidence -Observation $observations
```

Korelacja jest offline: dokładny host bez rozróżniania wielkości liter, dla TCP również dokładny jawny port ze SPN. Nie przypisuje obserwacji aliasu do innej nazwy i nie zgaduje portu HTTP/instancji nazwanej. Brak DNS/AD/TCP nie dowodzi wycofania usługi. Decyzja zawsze INVESTIGATE.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN03.ps1
```

[Kontrakt SPN-03](docs/SPN-03-CONTRACT.md) | [Bramka SPN-03](docs/SPN-03-ACCEPTANCE.md)
