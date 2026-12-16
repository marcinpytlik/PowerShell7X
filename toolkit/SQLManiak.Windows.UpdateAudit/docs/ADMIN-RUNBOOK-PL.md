# SQLManiak.Windows.UpdateAudit
Podręcznik administratora i instrukcja wdrożeniowa

1.0.0 Preview — kandydat do wydania, 16 grudnia 2026 r.

## 1. Cel i granice narzędzia

Moduł zbiera obserwacje o aktualizacjach Windows, stanie systemu i wybranych sygnałach restartu. Pozwala archiwizować dane, porównywać stan przed i po oknie serwisowym oraz oceniać zgodność z polityką zatwierdzoną przez administratora. Raport HTML łączy wyniki wielu komputerów, także zadeklarowanych fizycznych węzłów FCI.

Moduł nie skanuje katalogu w poszukiwaniu nowych aktualizacji, nie instaluje, nie pobiera ani nie usuwa poprawek. Nie zmienia Windows Update, konfiguracji klastra, zapory ani WinRM. Nie restartuje węzłów i nie wykonuje failover. DISM może zapisywać własne logi diagnostyczne. Wynik nie zastępuje niezależnego audytu bezpieczeństwa, oceny CVE ani zatwierdzenia zmiany produkcyjnej.

## 2. Przygotowanie środowiska

- Kolektor: PowerShell 7.4+ Core na Windows; zweryfikowany lokalnie na 7.6.11.
- Zdalny worker: Windows PowerShell 5.1 Desktop lub Core 7.4+, FullLanguage. Dodatni test na 5.1; inne konfiguracje wymagają odrębnej akceptacji. Test składni Desktop nie jest testem zdalnego wykonania.
- Uprawnienia: zatwierdzone cele, prawa odczytu CIM oraz istniejące uprawnienia do PowerShell Remoting. DISM może wymagać podwyższonej sesji po stronie celu; brak uprawnień jest wynikiem Error, nie zachętą do osłabiania polityk bezpieczeństwa.
- Zaufany istniejący lokalny katalog na raporty, z kontrolą dostępu, poza repozytorium i poza udziałami lub dowiązaniami.
- Testy jakości: Pester 5.7.1 i PSScriptAnalyzer 1.24.0, dostarczone zgodnie z polityką organizacji. Nie są wymagane do zwykłego importu i audytu.

Pobierz zatwierdzoną rewizję repozytorium. Przejrzyj kod modułu i testy na tej rewizji, odnotuj hash oraz akceptację. Nie importuj nieznanego kodu na produkcji. Poniższe polecenia wykonuj w katalogu głównym PowerShell7X.

```powershell
$dir = './toolkit/SQLManiak.Windows.UpdateAudit'
$modulePath = Join-Path $dir 'SQLManiak.Windows.UpdateAudit.psd1'
git rev-parse HEAD
Test-ModuleManifest -Path $modulePath
Import-Module -Name $modulePath -Force
Get-Command -Module SQLManiak.Windows.UpdateAudit
```

Nie ma obowiązku instalowania modułu globalnie; import przez kontrolowaną ścieżkę jest wystarczający. Do aktualizacji wybierz zatwierdzoną rewizję i powtórz testy. Do wycofania wybierz udokumentowaną wcześniejszą rewizję, bez zmieniania istniejących snapshotów.

## 3. Dziesięć funkcji publicznych

| Polecenie | Zastosowanie i główne wejście |
|---|---|
| Get-SqlManiakWindowsUpdateInventory | -Local, -CimSession lub -PSSession; opcje pakietów, historii i stanu |
| Get-SqlManiakWindowsUpdateBatch | -ComputerName lub -PSSession; ThrottleLimit i budżety czasu |
| Export-SqlManiakWindowsUpdateReport | -Inventory, -Format JSON/CSV, -Path |
| Export-SqlManiakWindowsUpdateSnapshot | -Inventory, -Path; wersjonowana koperta SHA-256 |
| Import-SqlManiakWindowsUpdateSnapshot | -Path; odczyt i kontrola integralności |
| Compare-SqlManiakWindowsUpdateSnapshot | -Before, -After; różnice między obserwacjami |
| Import-SqlManiakWindowsUpdateBaseline | -Path; import jawnej polityki JSON |
| Test-SqlManiakWindowsUpdateCompliance | -Inventory, -Baseline, opcjonalne -AsOfUtc |
| Compare-SqlManiakWindowsUpdateFciNode | -Inventory, -Group, MaxAgeHours, MaxComparisonSpanMinutes |
| Export-SqlManiakWindowsUpdateHtmlReport | -Inventory, -Path; opcjonalne -Baseline, -FciGroup, -SnapshotDelta |

Szczegóły parametrów można odczytać z Get-Command oraz Get-Help. Wszystkie funkcje oceniające i raportujące pracują na przekazanych obiektach, bez połączenia z audytowanymi serwerami. Eksport zapisuje nowy plik i obsługuje WhatIf.

## 4. Inwentaryzacja lokalna i interpretacja danych

```powershell
$options = @{
    Local=$true; IncludePackages=$true; IncludeHistory=$true
    IncludeSystemState=$true; HistoryLimit=300
}
$inventory = @(Get-SqlManiakWindowsUpdateInventory @options)
$inventory.Sources | Format-Table Source, Status, Reason, RecordCount
$inventory.Sources | Where-Object Source -eq 'SystemState' |
    Select-Object -ExpandProperty Records | Format-List
```

| Źródło | Zakres i ograniczenie |
|---|---|
| OperatingSystem | Nazwa systemu, wersja, build, architektura; nie pełny poziom aktualizacji |
| QFE | Obserwowane wpisy Win32_QuickFixEngineering; nie kompletna lista aktualizacji |
| DISM | Pakiety i stany, w tym Installed i Superseded; nie każdy stan oznacza instalację |
| WUAHistory | Istniejące zdarzenia historii, limitowane; udana instalacja w historii nie dowodzi obecnego stanu |
| SystemState | Build/UBR, ostatni start, uptime, wybrane sygnały restartu |

Observed oznacza udany odczyt źródła, Partial niepełną lub częściowo nieznaną obserwację, Error błąd odczytu, NotRequested źródło niewybrane. RecordCount jest liczbą zebranych rekordów, a nie liczbą wszystkich zainstalowanych aktualizacji. Null po błędzie nie oznacza zera. W lokalnym HTML NotReported informuje o braku zbiorczego statusu kolekcji.

SignalObserved oznacza pozytywny sygnał restartu. NoSelectedSignalObserved oznacza brak pięciu wybranych sygnałów, a Unknown niewystarczające informacje. Nie jest to samodzielna decyzja o restarcie. BuildStatus Observed potwierdza zgodność wartości użytych do FullBuild w ramach odczytu. Daty surowe pozostają zachowane; moduł nie zgaduje formatu lokalnego.

## 5. Odczyt zdalny i wiele fizycznych serwerów

Nazwy w przykładach są fikcyjne. Wybierz wcześniej zatwierdzone fizyczne hosty, nie wirtualne nazwy instancji SQL. Używaj bieżącego uprawnionego kontekstu lub sesji utworzonych zgodnie z polityką organizacji. Nie zmieniaj TrustedHosts, nie deleguj poświadczeń i nie otwieraj dodatkowych portów tylko po to, aby zaliczyć audyt.

```powershell
$session = $null
try {
    $session = New-PSSession -ComputerName 'node1.example.test' -ErrorAction Stop
    $opts = @{PSSession=$session; IncludePackages=$true
        IncludeHistory=$true; IncludeSystemState=$true}
    $inventory = @(Get-SqlManiakWindowsUpdateInventory @opts)
} finally {
    if ($null -ne $session) { Remove-PSSession -Session $session }
}
$inventory | Format-Table RequestedComputerName, ComputerName, CollectionStatus
```

Wariant CIM korzysta wyłącznie z OS/QFE. ComputerName pochodzi z pojedynczego odczytu OS; w razie braku zostaje null. RequestedComputerName to nazwa sesji. Zaufany kod workerów PSSession jest przesyłany w pamięci, bez instalowania modułu na celu.

```powershell
$cim = New-CimSession -ComputerName 'node1.example.test'
try {
    $cimInventory = @(Get-SqlManiakWindowsUpdateInventory -CimSession $cim)
} finally { Remove-CimSession -CimSession $cim }
```

Dla 1–64 zatwierdzonych celów użyj batch. W trybie nazw moduł otwiera sesje sekwencyjnie, następnie wykonuje zadania równolegle. Zaczynaj od małej grupy, np. dwóch węzłów i ThrottleLimit 2. Timeout celu obowiązuje od zlecenia zadania; anulowanie jest próbą, nie dowodem zakończenia pracy zdalnej. Batch sprząta tylko własne sesje i zadania.

```powershell
$batch = @{
    ComputerName=@('node1.example.test','node2.example.test')
    ThrottleLimit=2; ConnectionTimeoutSec=30; TargetTimeoutSec=180
    IncludePackages=$true; IncludeHistory=$true; IncludeSystemState=$true
}
$inventory = @(Get-SqlManiakWindowsUpdateBatch @batch)
$inventory | Format-Table RequestedComputerName, CollectionStatus, JobCleanupStatus
```

Nie pomijaj błędnych celów. Status Partial oznacza, że część źródeł nie jest w pełni potwierdzona. Requested/Failed przy sprzątaniu wymaga osobnego sprawdzenia; nie zwiększaj automatycznie limitu czasu ani liczby prób.

## 6. Snapshot przed i po oknie serwisowym

Katalog C:\Audit jest przykładowy; musi istnieć, mieć właściwe ACL i nie być udziałem. Używaj unikalnych nazw plików. Eksport odmawia nadpisania, odrzuca m.in. względne ścieżki i niewłaściwe rozszerzenia. SHA-256 w kopercie wykrywa zmianę treści, nie uwierzytelnia autora. Nie zapisuj prawdziwych danych w repozytorium.

```powershell
$beforePath = 'C:\Audit\before-CHANGE001.json'
$afterPath  = 'C:\Audit\after-CHANGE001.json'
$inventory | Export-SqlManiakWindowsUpdateSnapshot -Path $beforePath
# Po zatwierdzonym oknie zbierz te same cele i źródła.
# $afterInventory = wynik kolejnej kolekcji
$afterInventory | Export-SqlManiakWindowsUpdateSnapshot -Path $afterPath
$before = Import-SqlManiakWindowsUpdateSnapshot -Path $beforePath
$after  = Import-SqlManiakWindowsUpdateSnapshot -Path $afterPath
$delta = @(Compare-SqlManiakWindowsUpdateSnapshot -Before $before -After $after)
$delta | Format-Table Target, Source, Change, Id, Reason
```

NewlyObserved i NoLongerObserved oznaczają zmianę obserwacji, a nie dowód instalacji lub usunięcia. StateChanged dotyczy stanu danego rekordu, BuildChanged zmiany potwierdzonego FullBuild. NoChange dotyczy tylko porównanych pól. NotComparable oznacza brak wystarczających danych. TargetOnlyBefore/After oznacza różny zakres celów, nie wyłączenie serwera.

## 7. Ocena baseline

Polityka jest odrębnym, wersjonowanym obiektem JSON, zatwierdzanym poza modułem. Przykład Demos/Fixtures/training-baseline.json zawiera fikcyjne KB i historyczne daty. Nie kopiuj wartości z przykładu jako wymagań produkcyjnych.

| Pole | Znaczenie |
|---|---|
| Format, SchemaVersion | SQLManiak.Windows.UpdateAudit.Baseline, 1 |
| BaselineId, BaselineVersion | Jednoznaczna identyfikacja zatwierdzonej wersji |
| ApprovedBy, ApprovedUtc | Metadane zewnętrznej akceptacji; nie podpis |
| ValidFromUtc, ValidUntilUtc | Okno ważności, koniec wyłączny |
| MaxAgeHours | Maksymalny wiek pełnego przedziału kolekcji |
| Targets | Jawne pary RequestedComputerName i ComputerName |
| BuildNumber, MinimumUBR | Dokładna rodzina build i minimalne UBR |
| RequiredKB | KB oraz tablice AcceptedReplacementKB, jawnie zatwierdzone |
| RequireNoRebootSignal | Czy wymagane są badane sygnały restartu |
| Exceptions | Cel, RuleId, zatwierdzający, powód, termin obowiązywania |

Przygotuj osobny baseline dla odpowiedniej rodziny systemu. Sprawdź z własnym procesem aktualizacji wymagany Build i UBR, zakres, ważność oraz zatwierdzone zamienniki. Brak KB w QFE daje Unknown, a nie dowód braku poprawki. Moduł nie wnioskuje o zamiennikach z historii WUA ani nazwy pakietu DISM. Wyjątek czasowy zachowuje pierwotny status i nie nadaje Compliant.

```powershell
$baseline = Import-SqlManiakWindowsUpdateBaseline -Path 'C:\Audit\approved-baseline.json'
$result = @(Test-SqlManiakWindowsUpdateCompliance -Inventory $inventory -Baseline $baseline)
$result | Format-Table Target, ComplianceStatus, Reason
$result | ForEach-Object { $_.Rules } |
    Format-Table RuleId, Status, Reason, Expected, Evidence
```

Compliant: wszystkie wymagania konkretnej polityki potwierdzone. NonCompliant: przynajmniej jedno niespełnione wymaganie bez aktywnego wyjątku. Unknown: niewystarczające lub nieaktualne dowody, niewłaściwy zakres albo wyjątek. Niezebrane cele z polityki również pojawiają się jako Unknown. Status NotAssessed oznacza brak oceny baseline.

## 8. Porównanie węzłów SQL Server FCI

Zadeklaruj grupę fizycznych węzłów, zgodnie ze sprawdzonym przez administratora WSFC zakresem. Moduł nie odkrywa ani nie weryfikuje członkostwa w klastrze. Porównuje każdą parę (2–16 węzłów), z uwzględnieniem wieku danych i przedziału kolekcji. Porównanie QFE/DISM wymaga tej samej potwierdzonej rodziny Build i kompletnego odczytu obu źródeł. Domyślne limity to 24 h i 60 min.

```powershell
$group = [pscustomobject]@{
    ClusterName = 'SQL-FCI-LAB'
    Nodes = @(
        [pscustomobject]@{RequestedComputerName='node1.example.test';ComputerName='NODE1'}
        [pscustomobject]@{RequestedComputerName='node2.example.test';ComputerName='NODE2'}
    )
}
$fciOpts = @{Inventory=$inventory; Group=$group
    MaxAgeHours=24; MaxComparisonSpanMinutes=60}
$fci = @(Compare-SqlManiakWindowsUpdateFciNode @fciOpts)
$fci | Format-Table NodeA, NodeB, Source, ComparisonStatus, Reason
```

SameObserved nie oznacza gotowości do failover. DifferentObserved opisuje różnice danych, OnlyOnA i OnlyOnB są kierunkowe, StateDifferences zachowuje zmianę stanu pakietu. Brak węzła, niepotwierdzona nazwa, różna rodzina Build lub błąd źródła daje NotComparable dla odpowiedniego zakresu. Decyzję o failover, restarcie i instalacji nadal podejmuje właściwy proces zmian infrastruktury.

## 9. Raportowanie i archiwizacja

```powershell
$json = @{Inventory=$inventory; Format='JSON'; Path='C:\Audit\inventory.json'}
$csv = @{Inventory=$inventory; Format='CSV'; Path='C:\Audit\inventory.csv'}
Export-SqlManiakWindowsUpdateReport @json
Export-SqlManiakWindowsUpdateReport @csv
$report = @{
    Inventory=$inventory; Baseline=$baseline; FciGroup=@($group)
    SnapshotDelta=$delta; Path='C:\Audit\audit-CHANGE001.html'
}
Export-SqlManiakWindowsUpdateHtmlReport @report
```

Obiekty muszą zostać przygotowane jak w poprzednich rozdziałach; argumenty Baseline, FciGroup i SnapshotDelta są opcjonalne. Raport HTML jest lokalny, bez skryptów i zasobów zewnętrznych. Sekcja Before/After pokazuje dostarczone różnice oddzielnie, nie dowodzi ich powiązania z bieżącą kolekcją. Zwykły JSON nie jest kopertą snapshotu. CSV posiada wiersze SourceSummary i osobne rekordy oraz ochronę przed typowymi formułami arkusza. Nadal traktuj plik jako dane wrażliwe.

## 10. Checklisty wdrożenia i pracy operacyjnej

Przed pierwszym audytem:

- Zatwierdź wersję kodu, listę fizycznych serwerów, uprawnienia i katalog wyników.
- Przeprowadź lokalną regresję, szkoleniowe demo i próbę jednego autoryzowanego celu.
- Zweryfikuj kolejno OS/QFE, opcjonalny DISM, WUA, SystemState i status sprzątania zadań.
- Ustal właściciela baseline oraz retencję raportów zgodną z zasadami organizacji.

Przed oknem serwisowym: zbierz wszystkie cele, zapisz snapshot i baseline użyty do oceny, utrwal braki. Po oknie: powtórz identyczny zakres, porównaj snapshot, oceń ten sam lub jawnie zmieniony baseline, wygeneruj HTML i przekaż różnice właścicielowi zmiany. Nie ukrywaj Unknown i błędów; nie ogłaszaj zgodności całego klastra na podstawie jednego węzła.

W razie błędu: zachowaj Reason, RequestedComputerName i status źródła. Nie publikuj szczegółów poświadczeń, prawdziwych list KB i nazw środowiska. Jeśli wynik pozostaje niepewny, zleć osobny zatwierdzony odczyt lub eskalację, nie zmianę konfiguracji bezpieczeństwa.

## 11. Laboratorium bez serwerów

Szkolenie wykorzystuje fikcyjne KB i deterministyczny czas 3 lutego 2026 r. Nie łączy się z Windows Update ani z serwerami. Ćwiczenie można wykonać bez uprawnień administratora, w osobnym katalogu lokalnym.

```powershell
$lab = Join-Path $env:TEMP ('WU-training-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $lab | Out-Null
$demo = Join-Path $dir 'Demos/Invoke-WindowsUpdateAuditDemo.ps1'
$r = & $demo -OutputDirectory $lab
$r.Compliance | Format-Table Target, ComplianceStatus, Reason
$r.Pairs | Format-Table NodeA, NodeB, Source, ComparisonStatus
Invoke-Item -LiteralPath $r.HtmlPath
```

Oczekiwane: NODE-A Compliant (jawny zamiennik i wymagany build), NODE-B NonCompliant (aktywny wyjątek BuildFloor daje Unknown dla tej reguły, ale badany sygnał restartu narusza politykę), NODE-C Unknown (niezebrany). Raport zawiera różnice przed/po i pary NotComparable związane z NODE-C. Demo tworzy 3 pliki: training-before.json, training-after.json, training-audit.html; odmawia nadpisania. WhatIf nie zapisuje plików.

## 12. Testy jakości i warunki wydania

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU04C.ps1
```

Skrypt wykonuje kontrolę składni źródeł workera w Windows PowerShell 5.1, regresję WU-01–03D, AST, Pester i PSScriptAnalyzer, a następnie demo oraz sprawdzenie struktury pliku Word. Oczekiwane 12 testów Pester bez niepowodzeń i pominięć. Diagnostyki nieblokujące są widoczne i wymagają przeglądu; nie są dowodem braku ryzyka. GitHub Actions wykonuje bramkę offline na hostowanym Windows, z przypiętymi zależnościami.

Weryfikacja wcześniejszej wersji 0.8.0 Preview obejmowała pozytywne lokalne i zdalne odczyty, porównania snapshotów, trzy statusy compliance, generowanie HTML, potwierdzenie działania na klastrze przez operatora oraz lokalną i hostowaną bramkę CI. Nie udowodniono pełnej macierzy FCI, rzeczywistej poprawki aliasu CIM, kontrolowanych negatywnych testów live ani rzeczywistego cyklu instalacji. Wydanie 1.0.0 Preview jest kandydatem do wydania, dopóki test WU-04C i CI nie zostaną zaakceptowane.

Źródła projektu: README oraz dokumenty akceptacyjne WU-01–WU-04C w toolkit/SQLManiak.Windows.UpdateAudit/docs. Repozytorium: https://github.com/marcinpytlik/PowerShell7X.
