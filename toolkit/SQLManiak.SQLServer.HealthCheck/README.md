# SQLManiak.SQLServer.HealthCheck

Phase 10 — 0.1.0-preview. Kandydat offline do kontroli przed i po oknie serwisowym. PowerShell 7.4+; rzeczywisty SQL Server 2016/2019/2022 na Windows i FCI/AG jeszcze niezweryfikowane. Nie instaluje poprawek, nie restartuje usług, nie wykonuje failover, nie uruchamia DBCC ani nie zmienia konfiguracji. Nie autoryzuje prac.

## Zakres źródeł

| Źródło | Dowody | Ograniczenia |
|---|---|---|
| Engine | build i lokalny czas startu silnika | DMV, osobne połączenie |
| Connectivity | transport, auth_scheme, szyfrowanie własnego połączenia | nie dowodzi łączności aplikacji, osobnego DNS/TCP ani konfiguracji SPN |
| Databases | widoczne stany, recovery model, read-only | nie sprawdza integralności danych; OFFLINE/RESTORING wymaga oceny |
| Services | status/startup type z DMV | nie pełny SCM i nie SSAS; Stopped = Warning |
| Jobs | job_id, enabled, ostatni widoczny wynik całego joba | brak wyniku Unknown; nie harmonogram/SLA ani pełna historia |
| Backups | ostatnie widoczne nie-copy-only D/I/L po database_guid | historia msdb lokalna, nie SLA, nie istnienie plików ani restore proof; L pomijane dla SIMPLE, tempdb pomijane |
| Storage | per database_id:file_id, wolumin i bajty | ostrzeżenie poniżej 10% (stały próg preview); nie pełna mapa dysków, I/O ani MPIO |
| AG | lokalne widoczne stany baz/replik | nie wszystkie repliki i nie failover readiness; zero wierszy Unknown |
| Configuration | wartość ustawiona i używana | nie wszystkie ustawienia instancji, zmiana = review |
| WSFC, SSAS, SPN, ErrorLog, DNS | dowody opisowe operatora | ręczne źródła ManualReview; brak automatycznego kolektora tych pięciu sekcji |

Wykorzystuj osobno istniejące SQLManiak.Cluster.UpdatePlanner (WSFC), SQLManiak.SPN.Audit (SPN), Windows.UpdateAudit (Windows/UBR/reboot), SQLServer.UpdateAudit (CU/GDR i fizyczne węzły). To wydanie nie importuje automatycznie ich schematów ani nie zastępuje runbooków. W szczególności dla ERRORLOG zweryfikuj wszystkie odpowiednie pliki obejmujące okno, z rotacją i strefą czasu; nie eksportuj surowej treści do publicznego repozytorium.

## Testy offline

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SQLServer.HealthCheck/Tests/Test-HC.ps1
pwsh -NoProfile -File ./toolkit/SQLManiak.SQLServer.HealthCheck/Demos/Invoke-HealthCheckDemo.ps1
```

Brak wymagania SqlServer, SQL Server, WSFC lub połączenia sieciowego. Demo korzysta wyłącznie z syntetycznych rekordów, zapisuje artefakty w nowym lokalnym katalogu tymczasowym.

## Zbieranie po przeniesieniu

Wymagany zatwierdzony SqlServer v22+ i aktualny kontekst Windows, certyfikat serwera zaufany i zgodny z nazwą. Nie instalujemy zależności, nie omijamy TLS. Połączenie i zapytania mają indywidualne timeouty; batch sekwencyjny do 64 endpointów, bez globalnego deadline. Nie zmieniaj praw na potrzeby zaliczenia testu. SQL 2022 ma różne wymagania uprawnień DMV, np. VIEW SERVER PERFORMANCE STATE dla sys.dm_os_sys_info i sys.dm_os_volume_stats, VIEW SERVER SECURITY STATE dla sys.dm_server_services. Widoczność msdb/sys.databases może być ograniczona. Każde źródło jest odrębne, a brak widocznych wierszy nie jest stanem zdrowym.

```powershell
Import-Module ./toolkit/SQLManiak.SQLServer.HealthCheck/SQLManiak.SQLServer.HealthCheck.psd1 -Force
Get-Module -ListAvailable SqlServer | Select-Object Name,Version
$run = 'CHG-SYNTHETIC-001'
$targets = @('tcp:sql-fci.example.test,1433')
$include = @('Engine','Connectivity','Databases','Services','Jobs',
             'Backups','Storage','AG','Configuration')
$before = @(Get-SqlManiakSqlHealthInventory -ServerInstance $targets -RunId $run -Stage Before -Include $include -MultiSubnetFailover)
$before | Select-Object Target,IdentityStatus,ServerName,PhysicalNode
$before.Sections | Select-Object Name,Status,Reason
Test-SqlManiakSqlHealth -Inventory $before | Format-Table
# Istniejący chroniony lokalny katalog; unikalne nazwy, bez nadpisywania
Export-SqlManiakSqlHealthSnapshot -Inventory $before -Path 'C:\Audit\hc-before.json'
```

Nazwy przykładowe; zastąp prawdziwymi zatwierdzonymi endpointami. Najpierw test z domyślnymi 3 źródłami na jednej instancji; potem jawnie rozszerz zakres. Odczyty osobnymi połączeniami; kontrola tożsamości przed/po i w każdym widocznym wierszu, nie atomowy snapshot ani blokada klastra. Limit 10000 rekordów na źródło; przekroczenie = Unknown. Duża historia msdb i DMV mogą generować koszt odczytu, rozpocznij od okna testowego.

Po oddzielnie zatwierdzonej i wykonanej aktualizacji, bez zmiany RunId, endpointów ani zakresu:

```powershell
$before = (Import-SqlManiakSqlHealthSnapshot -Path 'C:\Audit\hc-before.json').Inventory
$after = @(Get-SqlManiakSqlHealthInventory -ServerInstance $targets -RunId $run -Stage After -Include $include -MultiSubnetFailover)
Export-SqlManiakSqlHealthSnapshot -Inventory $after -Path 'C:\Audit\hc-after.json'
Compare-SqlManiakSqlHealth -Before $before -After $after | Format-Table
Export-SqlManiakSqlHealthReport -Inventory $after -Before $before -Format HTML -Path 'C:\Audit\hc-post.html'
```

Raport opcjonalnie CSV (BOM, ochrona formuł) lub JSON. Ścieżki bezwzględne, istniejący lokalny katalog, brak nadpisania i WhatIf. Digest wykrywa zmianę payloadu, nie podpisuje autora. Raporty mogą zawierać nazwy i konfigurację, przechowuj tylko w chronionym miejscu.

## Ręczne dowody

New-SqlManiakSqlHealthObservation przyjmuje dostarczone źródła (np. syntetyczne lub kopia jawnie przygotowanych danych). Nie można nimi autoryzować operacji. ManualReview to tylko opis wykonanej kontroli, nie automatyczny PASS. Przykład sekcji:
```powershell
$manual = [pscustomobject]@{
  Name='WSFC';Status='ManualReview';Reason='External review'
  Rows=@([pscustomobject]@{Key='ChangeTicket';Value='CHG-SYNTHETIC-001';Signal='Info'})
}
```
Zachowaj tożsamość i okres zebrania przy tworzeniu nowego obiektu, nie oznaczaj danych z innego węzła jako lokalnych. Wykorzystaj oryginalne raporty CUP/SPN/WU/SQLU jako osobne dowody. Brak ręcznego źródła pozostaje NotRequested/Unknown.

## Interpretacja

- Finding: pozytywny sygnał problemu, także z Partial; Review: ostrzeżenie lub ręczny dowód.
- NoFindingInVisibleRows: brak wykrytego problemu w dostępnych wierszach, niezależnie od kompletności środowiska; nie jest Healthy, Ready ani Go.
- Unknown: brak źródła, nieświeże dane (domyślnie 60 min, czas kolekcji maks. 15 min), błąd lub niepełna tożsamość.
- Porównanie wymaga tego samego RunId, endpointu, logicznej instancji, kolejności Before/After i przedziału maks. 48h. Fizyczna zmiana węzła powoduje NotComparable dla Storage i Services. Nowy/brakujący klucz widoczności nie jest dowodem utworzenia/usunięcia.
- NewFinding, FindingPersists, FindingNotReobserved, StateChangedReview, ObservedDifference to sygnały, nie dowód przyczyny. Zmiana build/start/metryk jest różnicą, nie z automatu awarią. Brak pogorszenia nie jest dowodem wymaganej gotowości.
- Nie ma automatycznej oceny SLA kopii ani harmonogramu jobów; operator porównuje z polityką per baza/job, a brak historii sprawdza z repozytorium zewnętrznym. Nie ma autoryzacji aktualizacji.

Źródła API: [sys.dm_os_sys_info](https://learn.microsoft.com/sql/relational-databases/system-dynamic-management-objects/sys-dm-os-sys-info-transact-sql), [sys.dm_os_volume_stats](https://learn.microsoft.com/sql/relational-databases/system-dynamic-management-objects/sys-dm-os-volume-stats-transact-sql), [sys.dm_server_services](https://learn.microsoft.com/sql/relational-databases/system-dynamic-management-views/sys-dm-server-services-transact-sql), [sys.dm_exec_connections](https://learn.microsoft.com/sql/relational-databases/system-dynamic-management-views/sys-dm-exec-connections-transact-sql), [msdb](https://learn.microsoft.com/sql/relational-databases/databases/msdb-database), [sp_readerrorlog](https://learn.microsoft.com/sql/relational-databases/system-stored-procedures/sp-readerrorlog-transact-sql).

## Podręcznik administratora

[SQLManiak_SQLServer_HealthCheck_Podrecznik_Administratora.docx](docs/SQLManiak_SQLServer_HealthCheck_Podrecznik_Administratora.docx) — instrukcja offline i kontrolowanego testu rzeczywistego.
