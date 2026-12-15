# SQLManiak.SPN.Audit — SPN-07

Status: SPN-01 VERIFIED; SPN-02 offline VERIFIED (PowerShell 7.6.11 / Windows), pozytywny odczyt live istniejącego konta PBIRS potwierdzony przez operatora. Negatywne testy live i pozostałe typy kont pozostają do weryfikacji laboratoryjnej SPN-06. SPN-03 offline VERIFIED (PowerShell 7.6.11 / Windows), pozytywne próby DNS/ADComputer/TCP potwierdzone przez operatora. Negatywne scenariusze dostawców i pozostałe topologie: SPN-06. SPN-04 offline VERIFIED (PowerShell 7.6.11 / Windows; klasyfikacja na danych syntetycznych). SPN-05 offline VERIFIED (PowerShell 7.6.11 / Windows; raporty, WhatIf, snapshoty, pakiet rekomendacji i cleanup na danych syntetycznych). SPN-06 offline VERIFIED (PowerShell 7.6.11 / Windows; 19 AST sources, Pester 13/13, PSScriptAnalyzer 25 reviewed nonblocking diagnostics; GitHub Actions offline PASS). Autoryzowany negatywny lab AD/DNS/TCP oraz dodatkowe typy kont/topologie nadal NOT RUN. SPN-07 offline VERIFIED (PowerShell 7.6.11 / Windows, pełna regresja SPN-01–07, Pester 13/13, 25 znanych nieblokujących diagnostyk, GitHub Actions PASS; demo 7 decyzji / 6 artefaktów). Wersja 0.7.0 preview (nie GA), PowerShell 7.6+ Core.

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

## SPN-04 — klasyfikacja offline

Bez ręcznej recenzji wynik to INVESTIGATE, nawet jeśli usługa nie odpowiada w DNS/AD/TCP. Aktywna usługa potwierdzona przez właściciela z referencją dowodu => KEEP. Udokumentowane wycofanie, sprawdzone zależności i brak niezrozumiałych sprzeczności => REMOVE-CANDIDATE, **nie zgoda na usunięcie**.

```powershell
$fixtureRoot = './toolkit/SQLManiak.SPN.Audit/Tests/Fixtures'
$inventory = @(Get-Content "$fixtureRoot/inventory-cases.json" -Raw | ConvertFrom-Json | Get-SqlManiakSpnInventory)
$observations = @(Get-Content "$fixtureRoot/evidence-cases.json" -Raw | ConvertFrom-Json)
$reviews = @(Get-Content "$fixtureRoot/review-cases.json" -Raw | ConvertFrom-Json -DateKind String)
$duplicates = $inventory | Get-SqlManiakSpnDuplicate
$inventory | Get-SqlManiakSpnEvidence -Observation $observations |
    Get-SqlManiakSpnClassification -Review $reviews -DuplicateSummary $duplicates -AsOfUtc '2026-01-20T12:00:00Z' |
    Select-Object RawSpn,Decision,ReasonCode,AdModificationAuthorized
```

Przykład syntetyczny ze stałą datą fixture: jeden REMOVE-CANDIDATE, pozostałe INVESTIGATE. W pracy rzeczywistej nie zmieniaj daty oceny w celu obejścia świeżości dowodów, trzymaj recenzje i raporty lokalnie. Domyślna ważność recenzji 30 dni (konfigurowalna 1–365; polityka projektu, nie standard AD). Administrator AD musi niezależnie zatwierdzić i wykonać ewentualną zmianę poza modułem.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN04.ps1
```

[Kontrakt SPN-04](docs/SPN-04-CONTRACT.md) | [Bramka SPN-04](docs/SPN-04-ACCEPTANCE.md)

## SPN-05 — raporty i snapshoty

Zachowaj wynik klasyfikatora w `$classification` (przykład SPN-04), a odczyt AD w `$inventory`. Lokalny katalog ma istnieć i mieć odpowiedni ACL; nie zapisuj do repo. Każdy eksport wymaga pełnej absolutnej ścieżki bez UNC — wybierz dysk lokalny pod swoją kontrolą. Pliku nie nadpisujemy; wersjonuj nazwy. W przypadku przerwanego zapisu zweryfikuj i usuń niekompletny plik ręcznie.

```powershell
# Istniejący katalog lokalny, poza repo; dostosuj do własnego środowiska.
$out = 'C:\Audit\SPN'
$classification | Export-SqlManiakSpnReport -Format HTML -Path (Join-Path $out 'report.html')
$classification | Export-SqlManiakSpnReport -Format CSV -Path (Join-Path $out 'report.csv')
$classification | Export-SqlManiakSpnReport -Format JSON -Path (Join-Path $out 'report.json')
$inventory | Export-SqlManiakSpnSnapshot -Path (Join-Path $out 'before.json')
$classification | New-SqlManiakSpnChangeRequest -Path (Join-Path $out 'change-request.json')

# Po niezależnie zatwierdzonej i wykonanej zmianie: zapisz nowy odczyt jako after.json.
$before = Get-Content (Join-Path $out 'before.json') -Raw | ConvertFrom-Json -DateKind String
$after = Get-Content (Join-Path $out 'after.json') -Raw | ConvertFrom-Json -DateKind String
Compare-SqlManiakSpnSnapshot -Before $before -After $after
```

JSON zachowuje surowe pola, HTML koduje wartości, CSV spłaszcza i prefiksuje teksty potencjalnie interpretowane jako formuły. Otwieraj CSV jako tekst przy nieufnych danych; ochrona zależy również od importera. Raporty mogą zawierać dane operacyjne. Pakiet zmian to rekomendacja bez wykonywalnych komend, nie zgoda na usunięcie. Domyślna ocena na bieżący czas UTC — historyczne fixtures mogą dać 0 kandydatów (przeterminowana recenzja). Porównanie dotyczy widocznych wartości SPN i trzech flag UAC, nie dowodzi zmian katalogowych ani pełnego stanu KCD/RBCD.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN05.ps1
```

[Kontrakt SPN-05](docs/SPN-05-CONTRACT.md) | [Bramka SPN-05](docs/SPN-05-ACCEPTANCE.md)

## SPN-06 — quality and security

Testy offline nie wymagają AD ani sieciowych dostawców. Dodatkowe zależności testowe instaluj świadomie z PSGallery w środowisku testowym (nie na serwerze produkcyjnym); moduł ich nie instaluje i sam ich nie wymaga.

```powershell
Install-Module Pester -RequiredVersion 5.7.1 -Scope CurrentUser
Install-Module PSScriptAnalyzer -RequiredVersion 1.24.0 -Scope CurrentUser
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN06.ps1
```

Bramki: regresja SPN-01–05, parser AST i allowlista poleceń, Pester z atrapami dostawców (AD, DNS, timeout TCP, alias i FCI), analiza PSScriptAnalyzer. Błędy i wybrane ostrzeżenia bezpieczeństwa blokują bramkę; pozostałe diagnostyki są jawnie raportowane do przeglądu. Eksport dodatkowo odrzuca Windows ADS, wykryte dyski sieciowe i katalogi będące reparse point/symlink. Weryfikacja ścieżek nie zastępuje ACL ani środowiska kontrolowanego przez operatora. Nie podawaj poświadczeń jako pól dowodów, atrybutów czy własnych obiektów.

Rzeczywista integracja to osobny, jawnie autoryzowany lab; skrypt nie przygotowuje AD, DNS ani reguł firewall. Nie wykonuj prób negatywnych na produkcji.

[Bramka SPN-06 i instrukcja lab](docs/SPN-06-ACCEPTANCE.md)

## SPN-07 — training and release preparation

[Runbook DBA / PBIRS](docs/PBIRS-RUNBOOK.md) | [Laboratorium 45 minut](docs/TRAINING-LAB.md) | [Bramka końcowa](docs/SPN-07-ACCEPTANCE.md) | [Changelog](docs/CHANGELOG.md)

Demo jest całkowicie offline, korzysta z fikcyjnego fixture, zapisuje sześć artefaktów w podanym istniejącym pustym katalogu lokalnym i symuluje zmianę wyłącznie w pamięci. Nie należy używać jego stałej daty oceny do produkcji. Testy:

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN07.ps1
```

Wydanie 1.0.0 pozostaje odrębną decyzją po rzeczywistym labie i przeglądzie ograniczeń. Offline PASS nie oznacza pełnej gotowości integracyjnej.

[Instrukcja praktycznego testowania PBIRS i SQL Server (Markdown)](docs/PBIRS-LOCAL-TEST.md) | [Instrukcja praktycznego testowania PBIRS i SQL Server (Word)](docs/SQLManiak_SPN_Audit_Instrukcja_Testowania_PBIRS.docx) — audyt kont, FCI i gMSA, raporty, sesje Kerberos, walidacja po zatwierdzonej zmianie AD oraz plan SPN-08 (niezaimplementowany).
