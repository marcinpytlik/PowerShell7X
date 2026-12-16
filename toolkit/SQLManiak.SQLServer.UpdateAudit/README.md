# SQLManiak.SQLServer.UpdateAudit

Phase 09 — 0.1.0 Preview, pełny kandydat offline. SQL Server 2016/2019/2022 na Windows to planowane cele testów integracyjnych; jeszcze nie zweryfikowane. Moduł nie instaluje CU/GDR, nie odpytuje katalogu online, nie wykonuje failover, nie restartuje usług, nie odczytuje tajnych danych ani nie zmienia konfiguracji.

## Zakres i model dowodów

- RunningEngine: stałe SELECT SERVERPROPERTY, dokładny ProductVersion, RTM/SP/CU, ProductBuildType (np. GDR gdy zwrócony), ProductUpdateReference, Edition, rzeczywisty ServerName, MachineName, PhysicalNode, InstanceName, IsClustered, IsHadrEnabled. Null nie oznacza RTM/GDR. Nie zgadujemy CU na podstawie numeru.
- AG: opcjonalny SELECT lokalnych widocznych wierszy DMVs. To nie pełna topologia ani zdrowie AG, zero widocznych wierszy = Unknown. Oddzielny odczyt, kontrola ServerName/PhysicalNode przy zwróconych wierszach.
- LocalRegistry: wyłącznie jawny odczyt lokalnego 64-bitowego rejestru map SQL i OLAP oraz Setup PatchLevel/Version/Edition. Brak klucza = Unknown, błąd = Error. PatchLevel rejestru nie jest dowodem wersji działającego silnika, historii instalacji ani aktualnego pliku wykonywalnego. Nie deklarujemy kompletnej inwentaryzacji komponentów (SSIS/SSRS/PBIRS/Writer/Browser poza zakresem).
- Batch: do 64 jawnie wskazanych instancji, sekwencyjnie, izolacja błędów; nie skanuje sieci, nie prowadzi równoległych operacji. Połączenia i zapytania mają limity czasu, bez obietnicy twardego timeoutu całego zadania.
- Katalog: dokładny lookup w zewnętrznej liście, bez domyślnego katalogu CU i bez ustalania najnowszej wersji. Baseline: zatwierdzona jawna lista dokładnych buildów dla pary RequestedInstance/ServerName. Wyższy build nie oznacza automatycznie zgodności między gałęziami CU/GDR.
- FCI: deklarowane przez operatora fizyczne węzły i nazwa instancji, porównanie potwierdzonego PatchLevel SQL w rejestrze. Działający engine oddzielnie. Brak węzła = NotComparable. Nie ustalamy członkostwa WSFC ani gotowości do failover. Użyj SQLManiak.Cluster.UpdatePlanner oddzielnie do dowodów WSFC.
- Snapshot: wersjonowana koperta z SHA-256, lokalny zapis bez nadpisywania; różnice obserwowane, nie dowód instalacji/usunięcia. Nie rekonstruujemy dat ani historii instalacji CU z niezweryfikowanych logów. Raport JSON/CSV/HTML pokazuje dostarczone oceny oddzielnie.

## Instalacja i test offline

PowerShell 7.4+ na Windows. Żaden test offline nie potrzebuje instancji SQL Server, modułu SqlServer ani rejestru Windows. Dla realnego odczytu silnika potrzebny jest wcześniej zatwierdzony moduł SqlServer v22+ i TLS z certyfikatem zaufanym oraz właściwą nazwą; nie instalujemy zależności automatycznie, nie wyłączamy walidacji certyfikatu, nie zapisujemy haseł. Używamy zintegrowanego uwierzytelnienia aktualnego kontekstu. DMV są opcjonalne i mogą wymagać dodatkowych praw odczytu.

```powershell
$dir = './toolkit/SQLManiak.SQLServer.UpdateAudit'
Import-Module (Join-Path $dir 'SQLManiak.SQLServer.UpdateAudit.psd1') -Force
Get-Command -Module SQLManiak.SQLServer.UpdateAudit
pwsh -NoProfile -File ./toolkit/SQLManiak.SQLServer.UpdateAudit/Tests/Test-SQLU.ps1
```

## Jeden kontrolowany test live dopiero po przeniesieniu

Nazwy przykładowe. Nie kopiuj rzeczywistych danych do repozytorium.

```powershell
Get-Module -ListAvailable -Name SqlServer | Select-Object Name,Version,Path
$engine = @(Get-SqlManiakSqlServerInventory -ServerInstance 'tcp:sql-fci.example.test,1433' -MultiSubnetFailover)
$engine | Format-List RequestedInstance,Status,Reason,ServerName,PhysicalNode,ProductVersion,ProductLevel,ProductUpdateLevel,ProductBuildType,ProductUpdateReference,Edition,IsClustered
```

Opcjonalnie dodaj -IncludeAvailabilityGroups dopiero gdy podstawowy odczyt działa. Nie zmieniaj uprawnień, certyfikatu ani ustawień SQL na potrzeby zaliczenia testu. Błąd źródła jest zachowany bez szczegółów wyjątku. Batch:

```powershell
$instances = @('tcp:sql-fci1.example.test,1433','tcp:sql-fci2.example.test,1433')
$inventory = @(Get-SqlManiakSqlServerBatch -ServerInstance $instances -MultiSubnetFailover)
$inventory | Format-Table RequestedInstance,ServerName,PhysicalNode,ProductVersion,Status
```

## Fizyczne węzły FCI

Na każdym zatwierdzonym fizycznym węźle (także pasywnym), z lokalnej sesji:

```powershell
$component = @(Get-SqlManiakSqlServerComponent -Local)
$component.Sources | Format-Table Source,Status
$component.Sources.Records | Format-Table Component,InstanceName,InstanceId,RegistryPatchLevel,Status
# Ścieżka przykładowa; istniejący lokalny katalog z ACL, unikalna nazwa
Export-SqlManiakSqlServerSnapshot -ComponentInventory $component -Path 'C:\Audit\node-component.json'
```

Bez podejmowania prób przełączenia klastra. Przenieś zatwierdzonym kanałem snapshoty do chronionego lokalnego katalogu kolektora. Na stacji analitycznej:

```powershell
$node1 = Import-SqlManiakSqlServerSnapshot -Path 'C:\Audit\node1-component.json'
$node2 = Import-SqlManiakSqlServerSnapshot -Path 'C:\Audit\node2-component.json'
$components = @($node1.ComponentInventory + $node2.ComponentInventory)
$fci = @(Compare-SqlManiakSqlServerFciNode -ClusterName 'FCI-LAB' -Nodes @('NODE1','NODE2') -InstanceName 'INST1' -ComponentInventory $components -EngineObservation $engine[0])
$fci | Format-List
```

Nazwy ComputerName w snapshotach muszą dokładnie odpowiadać deklarowanym fizycznym węzłom; nie zgadujemy aliasów. Porównanie registry PatchLevel nie jest porównaniem plików binarnych ani dowodem, że SQL na pasywnym węźle jest uruchamialny. Domyślna świeżość danych 24h.

## Baseline i raport

Przykładowy baseline w Demos/Fixtures jest fikcyjny, z historycznymi datami. Wymaga zewnętrznej akceptacji rzeczywistej listy buildów dla każdej instancji. Nie używaj przykładu produkcyjnie.

```powershell
$baseline = Import-SqlManiakSqlServerBaseline -Path 'C:\Audit\approved-baseline.json'
$compliance = @(Test-SqlManiakSqlServerCompliance -Inventory $inventory -Baseline $baseline)
$compliance | Format-Table Target,ObservedBuild,ComplianceStatus,Reason
$report = @{EngineInventory=$inventory;ComponentInventory=$components;Compliance=$compliance;FciComparison=$fci}
Export-SqlManiakSqlServerReport @report -Format HTML -Path 'C:\Audit\sql-audit.html'
Export-SqlManiakSqlServerReport @report -Format CSV -Path 'C:\Audit\sql-audit.csv'
Export-SqlManiakSqlServerReport @report -Format JSON -Path 'C:\Audit\sql-audit.json'
```

CSV UTF-8 z BOM do Excel, nie XLSX. Każdy eksport wymaga istniejącego lokalnego katalogu, odmawia nadpisania i obsługuje WhatIf. Dane wrażliwe; nie publikuj prawdziwych raportów. Ocena Baseline nie jest kontrolą CVE i nie oznacza zatwierdzenia aktualizacji.

## Snapshot przed/po

```powershell
Export-SqlManiakSqlServerSnapshot -EngineInventory $inventory -ComponentInventory $components -Path 'C:\Audit\before.json'
# Po osobno zatwierdzonym oknie zbierz te same instancje i węzły.
# $afterInventory i $afterComponents to ponownie zebrane obiekty.
Export-SqlManiakSqlServerSnapshot -EngineInventory $afterInventory -ComponentInventory $afterComponents -Path 'C:\Audit\after.json'
$before = Import-SqlManiakSqlServerSnapshot -Path 'C:\Audit\before.json'
$after = Import-SqlManiakSqlServerSnapshot -Path 'C:\Audit\after.json'
$delta = @(Compare-SqlManiakSqlServerSnapshot -Before $before -After $after)
$delta | Format-Table Target,Source,Instance,ComparisonStatus,BeforeBuild,AfterBuild
```

Porównuj te same tożsamości, chronologię i zakres. Nie wnioskuj o instalacji z różnic ani o braku zmian ze statusu NotComparable. Digest wykrywa niezgodność bajtów payload, nie uwierzytelnia autora.

Źródła API: [SERVERPROPERTY](https://learn.microsoft.com/sql/t-sql/functions/serverproperty-transact-sql), [Invoke-Sqlcmd](https://learn.microsoft.com/powershell/module/sqlserver/invoke-sqlcmd), [SQL Server versions](https://learn.microsoft.com/troubleshoot/sql/releases/find-my-sql-version), [component versions](https://learn.microsoft.com/troubleshoot/sql/releases/components-client-tools-versions).
