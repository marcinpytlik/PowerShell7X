# SQLManiak.SQLServer.ConfigurationAudit

Phase 11 — 0.1.0-preview. Audyt odczytowy i porównanie konfiguracji SQL Server, z opcjonalnym baseline zatwierdzonym przez operatora. Planowane cele integracyjne: SQL Server 2016, 2019, 2022 na Windows i FCI. Żadna funkcja nie zmienia ustawień, nie wykonuje RECONFIGURE, TRACEON/TRACEOFF, nie instaluje certyfikatów ani nie restartuje usług. Nie wydaje decyzji o gotowości produkcyjnej.

## Źródła

| Źródło | Dowody | Ograniczenia |
|---|---|---|
| ServerConfiguration | sys.configurations: value, value_in_use; m.in. max/min memory, MAXDOP, cost threshold | różnica nie dowodzi potrzeby restartu i nie jest rekomendacją zmiany |
| Databases | kompatybilność, recovery, page verify, statystyki, RCSI/SI, auto close/shrink, trustworthy, Query Store on | widoczne bazy i wybrane opcje, nie pełna konfiguracja |
| TempDB | logiczna nazwa pliku, typ, ścieżka, rozmiar i max (strony 8 KB), growth (strony lub %) z master i bieżącej tempdb | size może odzwierciedlać wzrost runtime, nie zmianę administratora; scope fizyczny |
| QueryStore | desired/actual mode, capture, max MB, cleanup, interval, readonly reason | jawna lista baz, nie odczyt treści zapytań; część pól tylko configured |
| TraceFlags | DBCC TRACESTATUS (-1), global status | nie odczyt parametrów startowych; brak wierszy Unknown, nie dowód wyłączenia |
| Listener | widoczne IP, port, typ i stan nasłuchu | nie pełna mapa sieci/firewall ani test klienta |
| Connection | auth_scheme, transport, encrypt_option własnego połączenia | nie dowód wszystkich połączeń, wersji TLS ani polityki serwera |
| NetworkRegistry | wyłącznie ForceEncryption, ForceStrictEncryption, Certificate z widocznych wpisów SuperSocketNetLib | dowód zapisanej konfiguracji, nie aktywnego certyfikatu, łańcucha, wersji TLS lub kompletności; brak klucza Unknown |
| Services | konta usług, startup type, status | nie hasła, gMSA/AD/SPN nie są weryfikowane; zakres DMV, nie pełne SCM |

Pole Configured i Effective rozróżnia obserwacje. Dla źródła z tylko jednym rodzajem wartości drugie pole pozostaje null. Nie używamy uniwersalnych rekomendacji MAXDOP/memory. Operator zatwierdza politykę per instancja. Brak lub błąd źródła nie jest dowodem zgodności. Dane (nazwy kont, ścieżki, IP, konfiguracje) chronić zgodnie z polityką firmy.

## Offline

PowerShell 7.4+:
```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SQLServer.ConfigurationAudit/Tests/Test-CA.ps1
pwsh -NoProfile -File ./toolkit/SQLManiak.SQLServer.ConfigurationAudit/Demos/Invoke-ConfigurationAuditDemo.ps1
```
Demo używa wyłącznie fikcyjnych danych i zapisuje lokalne artefakty w nowym katalogu tymczasowym.

## Kontrolowany test rzeczywisty

Zatwierdzony SqlServer v22+, aktualny kontekst Windows, zaufany certyfikat TLS o właściwej nazwie. Nie instalujemy modułu automatycznie, nie wyłączamy walidacji TLS i nie zapisujemy haseł. Najpierw jedna autoryzowana instancja z domyślnymi 3 źródłami, potem rozszerzaj zakres. W SQL 2022 poszczególne DMV mogą wymagać VIEW SERVER PERFORMANCE STATE lub VIEW SERVER SECURITY STATE; Query Store wymaga widoczności bazy. Nie podnoś uprawnień, aby wymusić PASS.

```powershell
Import-Module ./toolkit/SQLManiak.SQLServer.ConfigurationAudit/SQLManiak.SQLServer.ConfigurationAudit.psd1 -Force
$targets = @('tcp:sql-fci.example.test,1433')
$inventory = @(Get-SqlManiakSqlConfigurationInventory -ServerInstance $targets)
$inventory | Select-Object Target,IdentityStatus,ServerName,PhysicalNode,Build
$inventory.Sources | Select-Object Name,Status,Reason
$inventory.Sources | Where-Object Name -eq ServerConfiguration |
    Select-Object -ExpandProperty Rows | Format-Table Scope,Key,Configured,Effective
```

Dodatkowe źródła, przykład pojedynczego endpointu i zatwierdzonej bazy:
```powershell
$include = @('ServerConfiguration','Databases','TempDB','QueryStore','TraceFlags',
             'Listener','Connection','NetworkRegistry','Services')
$inventory = @(Get-SqlManiakSqlConfigurationInventory -ServerInstance $targets -Include $include -QueryStoreDatabase @('SyntheticDB') -MultiSubnetFailover)
```

Nazwy fikcyjne. Przy wielu instancjach jawny zestaw baz QueryStore jest stosowany do wszystkich endpointów; różne zakresy zbieraj oddzielnie. Brak dostępu do jednej bazy daje Partial całego źródła QueryStore, bez automatycznej oceny compliance dla tego źródła. Maks. 64 endpointy, 128 jawnych baz, 10000 rekordów na źródło. Czas na połączenie/zapytanie jest indywidualnie ograniczony, nie jest to twardy deadline całej kolekcji. Odczyty osobnymi połączeniami z kontrolą tożsamości przed/po i w wierszach (TraceFlags tylko przed/po), nie atomowa blokada. Awaria lub zmiana tożsamości daje Error, bez ujawnienia wyjątków.

## Baseline

Operator przekazuje JSON jako obiekt PowerShell. Przykład w Demos/Fixtures ma zamierzony fikcyjny zakres i daty, nie wdrażaj produkcyjnie. Reguła zawiera Target, ServerName, InstanceName, Source, Scope, Key, Field i dokładną tablicę AllowedValues (ciągi znaków, bez wildcard). Dla TempDB/Listener/Connection/NetworkRegistry/Services obowiązkowo PhysicalNode. Scope i Key są dokładne (case-sensitive), nie zgadujemy aliasów. Czas ważności i świeżość (60 min, czas kolekcji maks. 30 min). Duplicate/missing target, niepełne dane, brak wartości lub przeterminowanie = Unknown. Compliant oznacza tylko zgodność reguły, nie całej instancji. Przykład:
```powershell
$baseline = Get-Content -LiteralPath 'C:\Audit\approved-baseline.json' -Raw | ConvertFrom-Json
Test-SqlManiakSqlConfigurationCompliance -Inventory $inventory -Baseline $baseline |
    Format-Table Target,Source,Scope,Key,Field,ObservedValue,ComplianceStatus
```

## Snapshoty i drift

```powershell
Export-SqlManiakSqlConfigurationSnapshot -Inventory $inventory -Path 'C:\Audit\before.json'
# Po osobno zaakceptowanej zmianie zbierz identyczny zakres do $afterInventory
Export-SqlManiakSqlConfigurationSnapshot -Inventory $afterInventory -Path 'C:\Audit\after.json'
$before = (Import-SqlManiakSqlConfigurationSnapshot -Path 'C:\Audit\before.json').Inventory
$after = (Import-SqlManiakSqlConfigurationSnapshot -Path 'C:\Audit\after.json').Inventory
Compare-SqlManiakSqlConfiguration -Before $before[0] -After $after[0] | Format-Table
# Jawne porównanie dwóch różnych endpointów zebranych w tym samym oknie
Compare-SqlManiakSqlConfiguration -Before $inventory[0] -After $inventory[1] -AcrossInstances
```
Porównanie jednej logicznej instancji wymaga chronologii i okna do 48 h. AcrossInstances to jawna para, do 48 h różnicy czasu końca, nie dowód drift w czasie. Źródła fizyczne są nieporównywalne po zmianie węzła lub między instancjami. Missing/new key lub brak wartości nie oznacza dodania/usunięcia ustawienia. Wartości rozmiaru i runtime mogą zmieniać się bez ingerencji administratora.

```powershell
Export-SqlManiakSqlConfigurationReport -Inventory @($after[0]) -CompareBefore $before[0] -Baseline $baseline -Format HTML -Path 'C:\Audit\config-report.html'
```
HTML/CSV/JSON, WhatIf, brak nadpisania, wymagane bezwzględne ścieżki i istniejące lokalne chronione katalogi. Digest SHA256 wykrywa zmianę payloadu, nie podpisuje autora. Raport nie jest certyfikatem bezpieczeństwa. Przy wielu endpointach raport inventory/baseline obejmuje komplet, delta jest jawnie jedną parą.

API: [sys.configurations](https://learn.microsoft.com/sql/relational-databases/system-catalog-views/sys-configurations-transact-sql), [DBCC TRACESTATUS](https://learn.microsoft.com/sql/t-sql/database-console-commands/dbcc-tracestatus-transact-sql), [sys.dm_tcp_listener_states](https://learn.microsoft.com/sql/relational-databases/system-dynamic-management-views/sys-dm-tcp-listener-states-transact-sql), [SQL encryption](https://learn.microsoft.com/sql/database-engine/configure-windows/sql-server-and-client-encryption-summary).
