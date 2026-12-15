# SQLManiak.Windows.UpdateAudit

**0.2.0 Preview — WU-02A.** Odczytowa inwentaryzacja poprawek Windows na lokalnym systemie i wskazanych serwerach. PowerShell 7.4+ Core na Windows (do testów zalecane 7.6). Nie instaluje, nie wyszukuje online, nie pobiera ani nie usuwa aktualizacji. Nie zmienia konfiguracji Windows Update, CIM/WinRM ani firewall. Nie ocenia zgodności z aktualnym wymaganym baseline. Regresja offline i dodatnie testy lokalne OS/QFE/DISM/WUA zweryfikowane przez operatora na Windows / PowerShell 7.6.11. Zdalny CIM, eksport live i integracja Windows Server/FCI pozostają NOT RUN. Przy DISM użyj sesji z podwyższonymi uprawnieniami; awarii źródła nie interpretuj jako braku poprawek. Szczegóły w bramce WU-01.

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

Plan kolejnych faz: WU-02B — ustandaryzowane pełne zbieranie zdalne (DISM/WUA i SystemState wykonywane lokalnie na celu w zatwierdzonej sesji remoting); WU-02C — kontrola zakresu, równoległości i timeoutów; WU-03 — baseline zatwierdzonych poprawek, porównanie snapshotów, raport HTML i rozbieżności między węzłami; WU-04 — regresja Pester, CI i lab Windows Server/FCI. Nie są częścią WU-01.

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
