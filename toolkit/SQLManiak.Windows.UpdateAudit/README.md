# SQLManiak.Windows.UpdateAudit

**1.0.0 Preview — WU-04C (kandydat do wydania, oczekuje akceptacji).** Odczytowa inwentaryzacja poprawek Windows na lokalnym systemie i wskazanych serwerach. PowerShell 7.4+ Core na Windows (do testów zalecane 7.6). Nie instaluje, nie wyszukuje online, nie pobiera ani nie usuwa aktualizacji. Nie zmienia konfiguracji Windows Update, CIM/WinRM ani firewall. Ocenia zgodność wyłącznie względem jawnie przekazanego, zatwierdzonego zewnętrznie baseline; nie ustala najnowszych wymaganych poprawek. Regresja offline i dodatnie testy lokalne OS/QFE/DISM/WUA zweryfikowane przez operatora na Windows / PowerShell 7.6.11. Pozytywny test PSSession i działanie na FCI potwierdzone przez operatora; pełna macierz FCI, walidacja poprawki CIM na rzeczywistym aliasie i porównanie cyklu instalacji pozostają niezweryfikowane. Przy DISM użyj sesji z podwyższonymi uprawnieniami; awarii źródła nie interpretuj jako braku poprawek. Szczegóły w bramce WU-01.

## Szybki start

```powershell
Import-Module ./toolkit/SQLManiak.Windows.UpdateAudit/SQLManiak.Windows.UpdateAudit.psd1 -Force
$inventory = @(Get-SqlManiakWindowsUpdateInventory -Local)
$inventory.Sources | Select-Object Source,Status,Reason,RecordCount
$inventory.Sources | Where-Object Source -eq 'QFE' | Select-Object -ExpandProperty Records | Format-Table Id,Description,DateRaw,DateIso
```

Lokalnie można jawnie dołączyć pakiety DISM i ostatnie wpisy istniejącej historii WUA (wymagane odpowiednie uprawnienia; DISM może wymagać podwyższonej sesji i zapisuje własne logi diagnostyczne):

```powershell
$inventory = @(Get-SqlManiakWindowsUpdateInventory -Local -IncludePackages -IncludeHistory -HistoryLimit 300)
$inventory.Sources | Select-Object Source,Status,Reason,RecordCount,TotalAvailable
$inventory.Sources | Where-Object Source -eq 'DISM' | Select-Object -ExpandProperty Records | Where-Object State -eq 'Installed'
```

| Źródło | Zakres | Nie dowodzi |
|---|---|---|
| OperatingSystem | Nazwa, wersja, build, architektura | Pełny poziom patchy/UBR |
| QFE | Win32_QuickFixEngineering: poprawki raportowane przez CBS | Pełna lista wszystkich aktualizacji i MSI |
| DISM | Pakiety bieżącego obrazu, wraz ze stanem (np. Installed, Superseded, InstallPending) | Każdy pakiet to KB; każdy stan to zainstalowana poprawka |
| WUAHistory | Zarejestrowane zdarzenia instalacji/deinstalacji, kody operacji i wyników | Aktualny stan instalacji lub kompletna historia od początku życia systemu |

Źródła nie są zlewane na podstawie KB. Pole KB jest wskazówką tekstową, nie kluczem między źródłami. Daty lokalizowane pozostają w DateRaw; DateIso jest uzupełniane tylko z wartości typu DateTime/DateTimeOffset lub jednoznacznego ISO yyyy-MM-dd. WUA history jest ograniczana (domyślnie 200, maksymalnie 10000) i zachowuje kody, także niepowodzenia i deinstalacje. Status Observed oznacza tylko udany odczyt konkretnego źródła, Partial – ograniczony lub zmieniony zbiór, Error – nieudany odczyt, NotRequested – źródło nieuruchomione. Zero rekordów po udanym odczycie nie jest równoważne z Error; nie oceniaj zgodności na tej podstawie.

## Wiele serwerów

Podaj tylko zatwierdzone nazwy serwerów i istniejące uprawnienia. Moduł nie tworzy ani nie usuwa sesji CIM. Zdalny tryb WU-01 obsługuje OS/QFE; opcje DISM i WUA są wyłącznie lokalne. Nie włączaj WinRM ani nie zmieniaj firewall w celu wykonania testu. Błąd utworzenia sesji jest odrębnym błędem transportu przed uruchomieniem modułu — odnotuj go poza snapshotem. `OperationTimeoutSec` dotyczy zapytań CIM, nie jest gwarancją limitu czasu całej operacji DISM/WUA.

```powershell
$inventory = @()
$connectionFailures = @()
foreach ($server in @('server01.example.test','server02.example.test')) {
    $session = $null
    try {
        $session = New-CimSession -ComputerName $server -ErrorAction Stop
        $inventory += Get-SqlManiakWindowsUpdateInventory -CimSession $session -OperationTimeoutSec 30
    } catch {
        $connectionFailures += [pscustomobject]@{ ComputerName=$server; Status='Error'; Reason='SessionOrCollectionFailed' }
    } finally {
        if ($null -ne $session) { Remove-CimSession -CimSession $session }
    }
}
$connectionFailures | Format-Table
$inventory | ForEach-Object {
    $computer = $_.ComputerName
    $_.Sources | Select-Object @{n='ComputerName';e={$computer}},Source,Status,Reason,RecordCount
}
```

## Raporty

Użyj istniejącego lokalnego, kontrolowanego katalogu poza repo. Pliki nie są nadpisywane. W CSV każdy dostawca ma wiersz SourceSummary nawet przy błędzie; rekordy są osobnymi wierszami. CSV może być czytany jako tekst; wartości zaczynające się od znaków formuł są prefiksowane. JSON zachowuje dane źródłowe w strukturze snapshotu. Bezpieczeństwo katalogu i kontrola dostępu do raportów pozostają po stronie operatora (nie używaj udziałów, dysków mapowanych ani dowiązań).

```powershell
$inventory | Export-SqlManiakWindowsUpdateReport -Format JSON -Path 'C:\Audit\WindowsUpdates.json'
$inventory | Export-SqlManiakWindowsUpdateReport -Format CSV -Path 'C:\Audit\WindowsUpdates.csv'
```

Dla próby `-WhatIf` nie zapisuje pliku. Zapisuj również odrębny protokół nieudanych połączeń; nie traktuj pominiętych serwerów jako zweryfikowanych. Raporty mogą zawierać nazwy infrastruktury. Nie publikuj realnych danych w repo.

## Akceptacja i dalszy rozwój

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU01.ps1
```

Test syntetyczny nie kontaktuje się z AD, Windows Update ani zdalnymi hostami. Następnie wykonaj test live na pojedynczym zatwierdzonym hoście i porównaj QFE z Get-HotFix, bieżące pakiety z Get-WindowsPackage -Online i zdarzenia z historią Windows Update. WUA history może być obcięta; nie porównuj liczby zdarzeń do liczby pakietów. Szczegóły: [WU-01-ACCEPTANCE.md](docs/WU-01-ACCEPTANCE.md).

Plan kolejnych faz: WU-03 — baseline zatwierdzonych poprawek, porównanie snapshotów, raport HTML i rozbieżności między węzłami; WU-04 — regresja Pester, CI i lab Windows Server/FCI. Nie są częścią WU-01.

## Źródła Microsoft Learn

- [Win32_QuickFixEngineering](https://learn.microsoft.com/windows/win32/cimwin32prov/win32-quickfixengineering)
- [Get-WindowsPackage](https://learn.microsoft.com/powershell/module/dism/get-windowspackage)
- [Windows Update Agent IUpdateSearcher](https://learn.microsoft.com/windows/win32/api/wuapi/nn-wuapi-iupdatesearcher)

## WU-02A — Windows System State (lokalnie)

```powershell
$inventory = @(Get-SqlManiakWindowsUpdateInventory -Local -IncludeSystemState)
$inventory.Sources | Format-Table Source,Status,Reason,RecordCount
$inventory.Sources | Where-Object Source -eq SystemState |
    Select-Object -ExpandProperty Records | Format-List
```

Opcja `-IncludeSystemState` jest jawna i tylko lokalna. Pokazuje build z CIM i UBR z rejestru (FullBuild tylko przy zgodności), ostatni start UTC, uptime w sekundach, pięć sygnałów restartu (CBS, Windows Update, dwie wartości pending file rename oraz WUA SystemInfo). `SignalObserved` oznacza wykryty sygnał, `Unknown` — niepełne dane bez pozytywnych sygnałów, `NoSelectedSignalObserved` — brak wyłącznie badanych sygnałów. Nie jest to decyzja o restarcie ani pełna ocena compliance. Dane z odrębnych odczytów nie są atomowe. Nie zapisuje ścieżek plików z rejestru. W JSON/CSV pola stanu są dodatkiem do schematu v1; dotychczasowe cztery źródła pozostają bez zmian, jeśli opcja nie została podana. WU-02A: regresja WU-01, test syntetyczny oraz dodatni lokalny odczyt SystemState VERIFIED przez operatora (PowerShell 7.6.11 Core na Windows). Zdalne testy, niezależne porównania dostawców i kontrolowane przypadki live nadal NOT RUN.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU02A.ps1
```

Instrukcja, interpretacja i kryteria: [WU-02A-ACCEPTANCE.md](docs/WU-02A-ACCEPTANCE.md).

## WU-02B — Remote Collection (PowerShell Remoting)

Dodatkowy zestaw parametrów `-PSSession` używa istniejącej, autoryzowanej sesji. Moduł nie tworzy ani nie usuwa sesji, nie skanuje sieci, nie instaluje plików na celu i nie zmienia WinRM. Zaufany kod kolektora z dwóch stałych plików repozytorium jest przesyłany w pamięci, wykonywany lokalnie na celu w osobnym zakresie. Kolektor Windows z PowerShell 7.4+; worker przeznaczony dla Windows PowerShell 5.1 i Core 7.4+, FullLanguage (zgodność runtime obu wymaga potwierdzenia). Nie osłabiaj ograniczonych endpointów. WUA i DISM mogą wymagać odpowiedniego kontekstu administracyjnego.

```powershell
$session = $null
try {
    $session = New-PSSession -ComputerName 'server01.example.test' -ErrorAction Stop
    $inventory = @(Get-SqlManiakWindowsUpdateInventory -PSSession $session -IncludeSystemState)
    $inventory | Select-Object RequestedComputerName,ComputerName,CollectionStatus,CollectionReason,TargetPowerShellVersion,TargetPSEdition
    $inventory.Sources | Format-Table Source,Status,Reason,RecordCount
} finally {
    if ($null -ne $session) { Remove-PSSession -Session $session }
}
```

Na autoryzowanym celu można dodatkowo jawnie podać `-IncludePackages -IncludeHistory -HistoryLimit 50`. Tryb CIM pozostaje OS/QFE. WU-02B przetwarza sesje sekwencyjnie; `OperationTimeoutSec` dotyczy tylko zapytań CIM, nie stanowi limitu całego polecenia. Brak połączenia przy New-PSSession odnotuj osobno. Błąd już wskazanej sesji zwraca snapshot Error w zakresie żądanych źródeł. `RequestedComputerName` zachowuje cel sesji, `ComputerName` to obserwowana nazwa węzła (null przy błędzie transportu). JSON/CSV zachowują status, metadane silnika i osobne czasy kolektora oraz celu. Nie jest to dowód kryptograficzny tożsamości ani ocena compliance.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU02B.ps1
```

WU-02B: regresja WU-01–02B offline PASS oraz dodatni odczyt przez PSSession do Windows PowerShell 5.1 Desktop potwierdzone przez operatora (kolektor PowerShell 7.6.11 Core na Windows, sesja podwyższona). OS/QFE/DISM i historia WUA Observed; SystemState Partial z WuaRebootRequired Unknown. Przyczyna niedostępności tej właściwości pozostaje nieustalona. Endpoint zdalny Core 7.4+, pełne testy Windows Server/FCI, negatywne testy live i zdalny eksport rzeczywistych danych nadal NOT RUN. [Kontrakt i procedura testu](docs/WU-02B-ACCEPTANCE.md).

## WU-02C — Multi-Server Collection & Throttling

```powershell
$inventory = @(Get-SqlManiakWindowsUpdateBatch `
    -ComputerName 'server01.example.test','server02.example.test' `
    -IncludeSystemState -ThrottleLimit 2 -TargetTimeoutSec 180)
$inventory | Select-Object BatchOrdinal,RequestedComputerName,ComputerName,CollectionStatus,CollectionReason,CollectionDurationMilliseconds,CancellationStatus,JobCleanupStatus | Format-Table -AutoSize
```

Wybierz 1–64 zatwierdzone nazwy lub istniejące `-PSSession`. W trybie nazw moduł otwiera sesje sekwencyjnie na już dostępnych endpointach WSMan i usuwa tylko własne sesje; istniejących sesji operatora nie usuwa. Następnie wykonuje zadania równolegle z `-ThrottleLimit` (1–16, domyślnie 4). `-ConnectionTimeoutSec` ustawia WSMan OpenTimeout, `-TargetTimeoutSec` to budżet od momentu zlecenia zadania, `-OperationTimeoutSec` dotyczy tylko CIM. Żaden z nich nie jest gwarantowaną granicą czasu całej operacji/transportu. Po przekroczeniu budżetu kolektor podejmuje próbę Stop-Job i sprząta tylko własne zadanie; Requested nie dowodzi przerwania pracy na celu. Gdy anulowanie lub sprzątanie zawiedzie, zatrzymujemy kolejne starty. Wyniki normalnie kończonej serii zachowują kolejność wejścia, w tym błędy połączeń i timeouty. Dodatkowe pola JSON/CSV obejmują identyfikator serii, numer celu, czasy połączenia, czas kolekcji i status anulowania/sprzątania. Moduł nie zmienia konfiguracji systemu.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU02C.ps1
```

WU-02C: regresja WU-01–02C offline PASS oraz rzeczywisty batch w trybie nazw dla jednego zatwierdzonego celu VERIFIED przez operatora (PowerShell 7.6.11 Core na Windows). OS/QFE/DISM/WUA Observed, SystemState i zbiorcza kompletność Partial; JobCleanupStatus Succeeded. Równoległość i timeout/cancel potwierdzone syntetycznie, rzeczywiste 2+ cele, kontrolowane negatywne testy live, weryfikacja własności sesji i eksport danych rzeczywistych pozostają NOT RUN. [Kontrakt, ograniczenia i procedura](docs/WU-02C-ACCEPTANCE.md).

## WU-03A/B — Snapshot i porównanie obserwacji

Snapshot jest odrębnym, wersjonowanym formatem JSON z kontrolą SHA-256, nie zwykłym raportem JSON. Pracuje offline na zebranych danych. Poniższe dwa odczyty nie instalują poprawek. Użyj zatwierdzonego lokalnego katalogu (przykład korzysta z TEMP); zachowaj pliki w bezpiecznym miejscu poza repozytorium.

```powershell
$beforePath = Join-Path $env:TEMP ("wu-before-{0}.json" -f [guid]::NewGuid())
$afterPath = Join-Path $env:TEMP ("wu-after-{0}.json" -f [guid]::NewGuid())

Get-SqlManiakWindowsUpdateInventory -Local -IncludePackages -IncludeHistory -IncludeSystemState |
    Export-SqlManiakWindowsUpdateSnapshot -Path $beforePath

# Po zaplanowanym oknie serwisowym lub w ramach testu bez zmian:
Get-SqlManiakWindowsUpdateInventory -Local -IncludePackages -IncludeHistory -IncludeSystemState |
    Export-SqlManiakWindowsUpdateSnapshot -Path $afterPath

$before = Import-SqlManiakWindowsUpdateSnapshot -Path $beforePath
$after = Import-SqlManiakWindowsUpdateSnapshot -Path $afterPath
Compare-SqlManiakWindowsUpdateSnapshot -Before $before -After $after |
    Format-Table Target,Source,Change,Id,BeforeValue,AfterValue,Reason -AutoSize
```

Ten sam eksport przyjmuje wyniki zdalne i batch. `NewlyObserved` / `NoLongerObserved` opisują obserwacje, nie dowodzą instalacji/deinstalacji. Niepełne źródła dają `NotComparable`, a nie brak KB. Historia WUA nie jest listą zainstalowanych aktualizacji. SHA-256 wykrywa zmianę treści, nie uwierzytelnia autora. Ocena baseline jest odrębnym etapem WU-03C. Szczegóły: [WU-03AB-ACCEPTANCE](docs/WU-03AB-ACCEPTANCE.md).

WU-03A/B: regresja WU-01–03AB offline PASS oraz dodatni lokalny test dwóch rzeczywistych snapshotów (16.12.2026) potwierdzone przez operatora. QFE, DISM i FullBuild: NoChange. ComplianceStatus pozostaje NotAssessed. Rzeczywiste porównanie przed/po instalacji, zdalne snapshoty i FCI NOT RUN.

## WU-03C — Patch Baseline & Compliance Engine

`Import-SqlManiakWindowsUpdateBaseline` odczytuje wersjonowaną politykę JSON z zaufanego katalogu. Zawiera zatwierdzającego, okno ważności, maksymalny wiek danych, jawne mapowanie celu i obserwowanej nazwy, dokładną rodzinę build, minimalne UBR, wymagane KB i zaakceptowane zamienniki, opcjonalną regułę sygnałów restartu oraz czasowe wyjątki. Nie weryfikuje tożsamości zatwierdzającego ani nie pobiera katalogu poprawek. Przykład w `Tests/Fixtures/baseline-synthetic.json` jest fikcyjny i nie jest polityką produkcyjną.

```powershell
$baseline = Import-SqlManiakWindowsUpdateBaseline -Path 'C:\Audit\approved-baseline.json'
$result = @(Test-SqlManiakWindowsUpdateCompliance -Inventory $inventory -Baseline $baseline)
$result | Format-Table Target,ComplianceStatus,Reason
$result | ForEach-Object { $_.Rules } | Format-Table RuleId,Status,Reason,Expected,Evidence
```

Dane mogą pochodzić z kolekcji lub świeżo zaimportowanego snapshotu (`-Inventory $snapshot.Inventory`). Brak KB w QFE nie jest dowodem braku instalacji. WUA history i tekst pakietów DISM nie stanowią zastępczego dowodu KB. Wyjątki nie zmieniają niezgodności w Compliant. Niezebrane cele, niepasujący build, nieznane lub przestarzałe dane pozostają Unknown. Wynik dotyczy wyłącznie przekazanej polityki; nie potwierdza pełnego bezpieczeństwa, stanu CVE lub możliwości restartu. Ocena nie modyfikuje inventory i nie wykonuje operacji na Windows Update.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU03C.ps1
```

[Kontrakt i akceptacja WU-03C](docs/WU-03C-ACCEPTANCE.md).

WU-03C: regresja WU-01–03C offline PASS oraz trzy scenariusze na rzeczywistej lokalnej inwentaryzacji z tymczasową polityką testową (16.12.2026) potwierdzone przez operatora: Compliant / AllRequirementsMet, NonCompliant / RequirementFailed, Unknown / IncompleteOrExceptedEvidence. Nie jest to akceptacja produkcyjnej polityki aktualizacji. Rzeczywista polityka, zdalna ocena i FCI NOT RUN.

## WU-03D — Raport HTML i porównanie węzłów FCI

`Export-SqlManiakWindowsUpdateHtmlReport` tworzy samodzielny, lokalny raport HTML bez skryptów i zasobów zewnętrznych. Zawiera inwentaryzację, pokrycie źródeł, zaobserwowane rekordy oraz opcjonalne wyniki baseline, porównania grup węzłów i dostarczonego porównania snapshotów. Bez przekazania baseline status pozostaje NotAssessed. `Compare-SqlManiakWindowsUpdateFciNode` porównuje każdą parę jawnie zadeklarowanych fizycznych węzłów. Nie odkrywa ani nie weryfikuje członkostwa WSFC.

```powershell
$group = [pscustomobject]@{
    ClusterName = 'SQL-FCI-LAB'
    Nodes = @(
        [pscustomobject]@{ RequestedComputerName='node1.example.test'; ComputerName='NODE1' }
        [pscustomobject]@{ RequestedComputerName='node2.example.test'; ComputerName='NODE2' }
    )
}
# $inventory zawiera już obserwacje zatwierdzonych fizycznych węzłów.
Compare-SqlManiakWindowsUpdateFciNode -Inventory $inventory -Group $group |
    Format-Table NodeA,NodeB,Source,ComparisonStatus,Reason -AutoSize

Export-SqlManiakWindowsUpdateHtmlReport -Inventory $inventory -FciGroup @($group) `
    -Path 'C:\Audit\WindowsUpdateAudit.html'
```

Porównujemy FullBuild, QFE, DISM i wybrane sygnały restartu. Nieporównywalne dane dają NotComparable, a nie zgodność. Pakiety porównujemy wyłącznie w tej samej potwierdzonej rodzinie Build; domyślnie obserwacje muszą mieć maksymalnie 24 h i mieścić się w 60-minutowym wspólnym przedziale kolekcji. SameObserved oznacza zgodność jedynie porównanych pól, nie gotowość failover. Elementy OnlyOnA/OnlyOnB nie dowodzą instalacji/deinstalacji.

Opcjonalne `-Baseline $baseline` ocenia tę samą inwentaryzację, `-SnapshotDelta $comparison` dodaje osobne porównanie przed/po (bez niezależnej weryfikacji powiązania). Używaj zaufanego lokalnego katalogu poza repozytorium. Nowy plik nie nadpisuje istniejącego, WhatIf nie zapisuje. Nie publikuj raportów rzeczywistej infrastruktury.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU03D.ps1
```

[Kontrakt i akceptacja WU-03D](docs/WU-03D-ACCEPTANCE.md).

WU-03D: regresja WU-01–03D offline PASS, rzeczywisty lokalny raport HTML wyświetlony i zweryfikowany wizualnie, działanie na klastrze potwierdzone przez operatora (16.12.2026). Nie publikowano rzeczywistych danych infrastruktury. Szczegóły topologii i pełna macierz testów FCI nie zostały udostępnione; testy failover (poza zakresem) i porównanie cyklu instalacji poprawek NOT RUN. W WU-04A brak lokalnego CollectionStatus jest jawnie przedstawiany jako NotReported.

## WU-04A — Quality & Security Gates

W lokalnym raporcie HTML brak zbiorczego statusu kolekcji jest wyświetlany jako NotReported. W trybie CIM nazwa sesji jest RequestedComputerName, a ComputerName pochodzi z pojedynczego obserwowanego rekordu OS (CSName) lub pozostaje null. Nie zakładamy, że alias jest tożsamością fizycznego węzła. Zdalny protokół odrzuca nienumeryczne wersje oraz null w rekordach Observed/Partial.

Bramka uruchamia pełną regresję offline, kontrolę AST, 12 testów Pester i PSScriptAnalyzer. Zainstaluj zależności zgodnie z polityką organizacji przed testem; skrypt nie instaluje niczego automatycznie. Przypięte wersje to Pester 5.7.1 i PSScriptAnalyzer 1.24.0.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU04A.ps1
```

Wszystkie diagnostyki analizatora są widoczne; błędy i wybrane reguły bezpieczeństwa blokują bramkę, pozostałe wymagają przeglądu. AST to kontrola regresji, nie dowód bezpieczeństwa wszystkich zachowań runtime. Testy nie zastępują integracji Windows Server/FCI. Szczegóły: [WU-04A-ACCEPTANCE](docs/WU-04A-ACCEPTANCE.md).

WU-04A: końcowa bramka offline PASS (10 AST, pełna regresja, 12 Pester bez niepowodzeń/pominięć, 83 jawne nieblokujące diagnostyki analizatora) i dodatnie testy operatora 16.12.2026: lokalny HTML z NotReported oraz odczyt przez PSSession do Windows PowerShell 5.1 z zachowaniem Partial dla niekompletnego SystemState. Rzeczywista poprawka tożsamości CIM nadal wymaga testu integracyjnego. Nie zapisano rzeczywistych danych infrastruktury.

## WU-04B — GitHub Actions

Workflow [windows-update-audit-quality.yml](../../.github/workflows/windows-update-audit-quality.yml) uruchamia syntetyczną bramkę jakości na Windows dla zmian tego modułu lub workflow (PR do main, push na main i ręczne uruchomienie). WU-04B nie zmieniało funkcjonalności publicznej wersji 0.8.0 Preview; od WU-04C workflow wykonuje rozszerzoną bramkę.

```powershell
pwsh -NoProfile -NonInteractive -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU04B.ps1
```

Dodatkowo sprawdza składnię źródeł workera parserem Windows PowerShell 5.1, nie uruchamiając źródeł. CI wymaga publicznego dostępu do PSGallery w celu instalacji przypiętych wersji zależności; testy nie wykonują operacji Windows Update ani zdalnej integracji. Wynik hosted CI trzeba potwierdzić w Actions niezależnie od testu lokalnego. Nie zmieniono branch protection. [Procedura akceptacji WU-04B](docs/WU-04B-ACCEPTANCE.md).

WU-04B: lokalna bramka PASS (PowerShell 7.6.11) i pierwszy hosted CI PASS (PowerShell 7.6.10, [Actions run 49729598727](https://github.com/marcinpytlik/PowerShell7X/actions/runs/49729598727), 16.12.2026). Parser Desktop: 3 źródła, AST: 10, Pester: 12/12, 83 jawne diagnostyki nieblokujące. Weryfikacja dotyczy testów syntetycznych, nie rzeczywistej integracji. Nie zmieniono ochrony main.


## WU-04C — dokumentacja, wdrożenie i szkolenie

- [Podręcznik administratora (Markdown)](docs/ADMIN-RUNBOOK-PL.md)
- [SQLManiak_Windows_UpdateAudit_Podrecznik_Administratora.docx](docs/SQLManiak_Windows_UpdateAudit_Podrecznik_Administratora.docx)
- [Laboratorium 45 minut](docs/TRAINING-LAB-PL.md)
- [Historia zmian](docs/CHANGELOG.md)
- [Warunki akceptacji](docs/WU-04C-ACCEPTANCE.md)

```powershell
$lab = Join-Path $env:TEMP ('WU-training-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $lab | Out-Null
$r = & ./toolkit/SQLManiak.Windows.UpdateAudit/Demos/Invoke-WindowsUpdateAuditDemo.ps1 -OutputDirectory $lab
$r.Compliance | Format-Table Target, ComplianceStatus, Reason
Invoke-Item -LiteralPath $r.HtmlPath
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU04C.ps1
```

Dane demo są fikcyjne, z czasem oceny 2026-02-03. Nie używaj ich jako baseline produkcyjnego. WU-04C nie rozszerza publicznego API ani operacji live. Wersja 1.0.0-preview nie jest certyfikacją produkcyjną.
