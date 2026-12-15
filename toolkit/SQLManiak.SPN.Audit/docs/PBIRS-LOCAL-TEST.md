# Instrukcja testowania SQLManiak SPN Audit dla PBIRS i SQL Server

Wersja modułu 0.7.0 Preview, baseline 2f2adb7. SPN-01–07 offline PASS; pozostała integracja laboratoryjna NOT RUN.

Celem jest sprawdzenie kont usługowych Power BI Report Server i SQL Server, w tym FCI i gMSA, oraz przygotowanie dowodów dla administratorów AD. Nie zmieniamy konfiguracji AD, usług, DSN, raportów produkcyjnych ani delegacji. Nie potrzebujesz prawa zapisu do katalogu.

## 1. Przygotowanie

- Użyj PowerShell 7.6.11 na stacji administracyjnej Windows, z własnego konta domenowego uprawnionego do odczytu. Nie uruchamiaj jako konto PBIRS ani SQL Agent proxy.
- Do odczytu live potrzebny jest RSAT ActiveDirectory. Ustal dokładny sAMAccountName konta usługi, właściwy DC i DN przeszukiwanej domeny/OU. Konto gMSA/komputer ma zwykle końcowy znak $.
- Wskaż lokalny katalog audytu poza repozytorium, z ograniczonym ACL. Nie publikuj rzeczywistych SPN, GUID-ów, raportów, logów ani poświadczeń.
- Pierwsze uruchomienie ogranicz do odczytu AD i analizy offline. Próby DNS/TCP tylko na uzgodnionych celach.

~~~powershell
Set-Location 'C:\Git\PowerShell7X'
git status
git log -1 --oneline
$PSVersionTable.PSVersion
Get-Module -ListAvailable ActiveDirectory
$modulePath = './toolkit/SQLManiak.SPN.Audit/SQLManiak.SPN.Audit.psd1'
Import-Module $modulePath -Force
Get-Module SQLManiak.SPN.Audit | Select-Object Name,Version
Get-Command -Module SQLManiak.SPN.Audit
~~~

Oczekiwane: moduł 0.7.0, 13 funkcji, czyste repo i dostępny RSAT. Brak RSAT lub uprawnień oznacza przerwanie fazy live. Nie instaluj niczego na produkcji bez zgody.

## 2. Kontrola offline

Pełna bramka wymaga Pester 5.7.1 i PSScriptAnalyzer 1.24.0, zweryfikowanych w akceptacji offline. Uruchom z katalogu repozytorium:

~~~powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN07.ps1
if ($LASTEXITCODE -ne 0) { throw 'Offline gate failed.' }
~~~

Oczekiwane: SPN-01–07 PASS, AST 19 źródeł, Pester 13/13, bramka analizatora PASS. Znane 25 nieblokujących diagnostyk przejrzano w akceptacji SPN-06. Nowe błędy lub blokujące ostrzeżenia wymagają analizy przed live. Test demonstracyjny używa tylko danych fikcyjnych i sprząta pliki tymczasowe.

## 3. Pierwszy audyt konta PBIRS

Podstaw zatwierdzone wartości zamiast fikcyjnych. Account to sAMAccountName bez prefiksu domena\. W tej samej sesji wykonuj dalsze kroki. Nie wstawiaj haseł ani dodatkowych kont bez uzgodnienia.

~~~powershell
$account = 'svc-pbirs'
$dc = 'dc.example.test'
$base = 'DC=example,DC=test'
$scope = @{Account=$account; Server=$dc; SearchBase=$base}
$inventory = @(Get-SqlManiakSpnInventory @scope)
$inventory | Select-Object SamAccountName,ObjectGuid,
    ReadStatus,SpnReadStatus,Reason
$inventory | Get-SqlManiakDelegationState | Format-List
$inventory.Spns | Format-Table RawSpn,ParseStatus,
    ServiceClass,HostName,Port,InstanceName
$inventory.Spns.Count
~~~

Jeżeli ReadStatus nie jest Observed albo SpnReadStatus nie jest ValuesReturned, nie przechodź do oceny kandydatów. Dla konta z ok. 30 SPN porównaj liczbę i wartości z odczytem administratora AD z tego samego DC.

| Obserwacja | Interpretacja |
|---|---|
| TrustedForDelegation=False | Bit delegacji nieograniczonej wyłączony. |
| TrustedToAuthForDelegation=False | Bit protocol transition klasycznej KCD wyłączony. Nie wyklucza KCD bez protocol transition ani RBCD. |
| KcdStatus=NotReturnedOrEmpty | Brak zwróconych wartości; możliwa pusta lub nieczytelna właściwość. |
| RbcdTargetStatus | Dotyczy deskryptora na odczytanym obiekcie, nie efektywnego prawa do wszystkich zasobów. |
| Parsed / Unsupported | Wynik parsera, nie dowód użycia SPN. |

Moduł wykrywa duplikaty tylko w przekazanych snapshotach. Brak duplikatów przy odczycie jednego konta nie dowodzi unikatowości w lesie; szerszą weryfikację wykonuje administrator AD.

## 4. Ocena hostów i usług

Zacznij od CMDB, dokumentacji likwidacji, właścicieli usług, aliasów DNS, VNN/listenerów SQL, konfiguracji aplikacji, jobów SSIS i starych raportów. Dla zatwierdzonego celu można zebrać obserwacje. Nie skanuj portów ani fizycznych węzłów zamiast nazwy usługi. Jeśli brak zgody, zostaw pustą tablicę obserwacji.

~~~powershell
$observations = @()
# Opcjonalnie: odkomentuj i podstaw zatwierdzone cele.
# $hostName = 'sql-fci.example.test'
# $observations += Resolve-SqlManiakSpnHost -HostName $hostName -Live
# $adScope = @{HostName=$hostName;Server=$dc;SearchBase=$base}
# $observations += Get-SqlManiakSpnComputer @adScope -Live
# $endpoint = @{HostName=$hostName;IPAddress='192.0.2.30';Port=1520}
# $observations += Test-SqlManiakSpnEndpoint @endpoint -Live
$duplicates = $inventory | Get-SqlManiakSpnDuplicate
$evidence = @($inventory |
    Get-SqlManiakSpnEvidence -Observation $observations)
$classification = @($evidence |
    Get-SqlManiakSpnClassification -DuplicateSummary $duplicates)
$classification | Format-Table RawSpn,Decision,ReasonCode
~~~

Bez recenzji wynik ma pozostać INVESTIGATE, nawet jeśli DNS nie odpowiada, obiektu komputera nie widać albo TCP ma timeout. TCP potwierdza tylko możliwość nawiązania połączenia, nie użycie SPN. Nie zgadujemy portu HTTP ani nazwanej instancji SQL. Duplikaty w przekazanym zakresie lub niekompletne odczyty wymagają wyjaśnienia.

## 5. Raport dla administratorów AD

Użyj istniejącego, zatwierdzonego katalogu bazowego, np. C:\Audit\SPN. Powstanie nowy podkatalog na każde wykonanie. Raport początkowy bez recenzji powinien mieć zero kandydatów do usunięcia.

~~~powershell
$root = 'C:\Audit\SPN'
if (-not (Test-Path -LiteralPath $root -PathType Container)) {
    throw 'Utworz zatwierdzony katalog bazowy.'
}
$out = Join-Path $root ([guid]::NewGuid().ToString('N'))
[void] [System.IO.Directory]::CreateDirectory($out)
foreach ($format in 'HTML','CSV','JSON') {
    $path = Join-Path $out "report.$($format.ToLowerInvariant())"
    $classification | Export-SqlManiakSpnReport -Format $format -Path $path
}
$inventory | Export-SqlManiakSpnSnapshot -Path (Join-Path $out 'before.json')
$path = Join-Path $out 'initial-review-packet.json'
$packet = $classification | New-SqlManiakSpnChangeRequest -Path $path
$packet | Select-Object CandidateCount,BlockedCount,
    ApprovalStatus,AdModificationAuthorized
~~~

HTML otwórz lokalnie, CSV importuj jako tekst. SHA256 nie jest podpisem. Pakiet nie zawiera poleceń zmieniających AD. Nie nadpisuj istniejących plików.

Gdy właściciel potwierdzi wycofanie usługi, przygotuj aktualną recenzję zgodnie z kontraktem SPN-04. Wymaga ona zgodnego GUID, surowej wartości SPN, recenzenta, czasu UTC, referencji do potwierdzenia właściciela, dowodu stanu usługi i zależności oraz sprawdzenia aliasów, klastrów, konsumentów i konfliktu własności. Pozytywna obserwacja infrastruktury wymaga wyjaśnienia. Nie ustawiaj flag na true bez potwierdzenia. Recenzje przechowuj lokalnie jako tablicę JSON.

~~~powershell
# Dopiero po otrzymaniu zweryfikowanych recenzji.
$reviewPath = Join-Path $out 'verified-reviews.json'
$reviews = @(Get-Content -LiteralPath $reviewPath -Raw |
    ConvertFrom-Json -DateKind String)
$reviewArgs = @{Review=$reviews;DuplicateSummary=$duplicates}
$reviewed = @($evidence | Get-SqlManiakSpnClassification @reviewArgs)
$path = Join-Path $out 'reviewed-packet.json'
$reviewed | New-SqlManiakSpnChangeRequest -Path $path
~~~

Ocena używa bieżącego czasu UTC; domyślny limit wieku recenzji 30 dni. REMOVE-CANDIDATE wymaga niezależnej akceptacji AD i nie autoryzuje usunięcia. Poproś AD o potwierdzenie właściciela, weryfikację zależności i zaplanowanie rollbacku.

## 6. Weryfikacja rzeczywistej tożsamości RDL i ODBC

W opisanym środowisku użytkownik uruchamia raport, PBIRS działa na odrębnym koncie usługi, RDL ma zapisane poświadczenia Windows z Trusted_Connection=True, a opcja impersonacji użytkownika oglądającego raport jest odznaczona. Źródło DSN ma inne dane logowania. Nie przypisujemy automatycznie połączenia do konkretnego użytkownika; sprawdzamy efektywny kontekst sterownika i SQL.

Na serwerze PBIRS, tylko za zgodą, sprawdź nazwę i typ DSN oraz platformę sterownika, bez wyświetlania wszystkich atrybutów mogących zawierać dane uwierzytelniające:

~~~powershell
Get-OdbcDsn -Name 'NazwaZatwierdzonegoDSN' |
    Select-Object Name,DsnType,Platform,DriverName
~~~

W portalu PBIRS sprawdź tryb poświadczeń bez odczytywania haseł. W uzgodnionym raporcie diagnostycznym z takim samym źródłem danych lub podczas autoryzowanej korelacji rzeczywistej sesji SQL wykonaj:

~~~sql
SELECT ORIGINAL_LOGIN() AS original_login,
       SUSER_SNAME() AS current_login,
       @@SERVERNAME AS connected_server,
       c.net_transport, c.auth_scheme
FROM sys.dm_exec_connections AS c
WHERE c.session_id = @@SPID;
~~~

Jeśli DMV jest niedostępne, poproś o korelację sesji przez DBA; nie rozszerzaj uprawnień użytkownika. Wynik z SSMS uruchomionego przez DBA nie zastępuje testu sesji RDL/ODBC. Kerberos w tej sesji nie dowodzi delegacji użytkownika przeglądarki. NTLM nie jest sam w sobie dowodem niepowodzenia raportu.

Wykonaj zatwierdzone, świeże uruchomienia raportu dla dwóch uprawnionych użytkowników, sprawdź subskrypcje, jeśli występują, oraz niezależnie job SQL Agent uruchamiany przez proxy. Zapisz czas, wynik i efektywną tożsamość w lokalnym protokole. Nie restartuj usług, nie czyść biletów produkcyjnych, nie włączaj ponownie unconstrained delegation i nie modyfikuj źródeł danych na potrzeby audytu.

## 7. Porównanie po decyzji administratora AD

Dopiero po niezależnie zatwierdzonej i wykonanej zmianie przez AD, po potwierdzeniu replikacji, odczytaj te same konta z tego samego DC i zakresu. Nie zmieniaj uprawnień odczytu między próbami.

~~~powershell
$afterInventory = @(Get-SqlManiakSpnInventory @scope)
$path = Join-Path $out 'after.json'
$afterInventory | Export-SqlManiakSpnSnapshot -Path $path
$before = Get-Content (Join-Path $out 'before.json') -Raw |
    ConvertFrom-Json -DateKind String
$after = Get-Content $path -Raw | ConvertFrom-Json -DateKind String
Compare-SqlManiakSpnSnapshot -Before $before -After $after |
    Select-Object -ExpandProperty Results | Format-List
~~~

Oczekuj różnicy wyłącznie w zaplanowanych SPN. NoLongerObserved oznacza brak w nowej obserwacji, a nie samodzielny dowód usunięcia z AD. NotComparable oznacza brak podstaw do porównania. Ponów testy raportów, subskrypcji i Agent proxy oraz skontroluj tożsamość SQL. W przypadku regresji przerwij, przekaż zdarzenie administratorom i realizuj uzgodnioną procedurę rollbacku poza modułem.

## 8. Protokół zakończenia

| Test | Wynik do uzupełnienia |
|---|---|
| Offline SPN-01–07 | PASS / FAIL |
| Odczyt konta PBIRS i liczba SPN | PASS / FAIL / UNKNOWN |
| Delegacja i zakres odczytu | obserwacje / UNKNOWN |
| Zatwierdzone DNS/AD/TCP | PASS / FAIL / NOT RUN |
| Raport i pakiet rekomendacji | PASS / FAIL |
| RDL dla dwóch użytkowników, SQL auth_scheme | PASS / FAIL / NOT RUN |
| Subskrypcje i SQL Agent proxy | PASS / FAIL / NOT RUN |
| Ponowny odczyt po zmianie AD | PASS / FAIL / NOT RUN |

Przekaż administratorom AD tylko w uzgodnionym kanale raport, snapshot, pakiet, referencje dowodów, zakres odczytu i datę UTC. Nie przekazuj haseł. Brak zgody na test lub brak przesłanek pozostaje UNKNOWN/NOT RUN. Negatywne testy ACL, DNS, timeout/refusal oraz dodatkowe typy kont i topologie wykonujemy wyłącznie w izolowanym labie z instrukcją SPN-06. Wydanie v1.0.0 pozostaje odrębną decyzją.

## 9. Audyt kont usługowych SQL Server

Ten scenariusz dotyczy SQL Server 2022, instancji samodzielnych i FCI oraz kont domenowych i gMSA. Można go wykonać za pomocą modułu 0.7.0 Preview, ale ustalenie konfiguracji instancji i porównanie oczekiwanych SPN są na tym etapie ręczne. Wykonaj przygotowanie i regresję offline z punktów 1–2. Wszystkie nazwy kont, adresy i porty poniżej są przykładowe.

Na każdej docelowej instancji uruchom z uprawnieniami pozwalającymi czytać DMV:

~~~sql
SELECT servicename, service_account, status_desc,
       startup_type_desc, is_clustered, cluster_nodename
FROM sys.dm_server_services;

SELECT SERVERPROPERTY('ServerName') AS ServerName,
       SERVERPROPERTY('MachineName') AS MachineName,
       SERVERPROPERTY('ComputerNamePhysicalNetBIOS') AS PhysicalNode,
       SERVERPROPERTY('InstanceName') AS InstanceName,
       SERVERPROPERTY('IsClustered') AS IsClustered;
~~~

Zapisz w lokalnej ewidencji osobno konto Database Engine, SQL Agent, nazwę usługi, nazwę VNN (dla FCI), nazwę instancji, rzeczywisty port TCP, aktywny węzeł i czas UTC. Ustal pełną nazwę DNS, którą wykorzystują klienci, również w przypadku aliasów. Konto usługi SQL Agent nie jest automatycznie właścicielem SPN Database Engine. Konto proxy audytuj odrębnie, jeżeli jest w zakresie. Nie rozszerzaj uprawnień SQL ani AD wyłącznie na potrzeby audytu.

Z własnego konta domenowego, z RSAT i zaimportowanym modułem, wykonaj odczyt konkretnego gMSA. Znak $ w sAMAccountName jest istotny.

~~~powershell
$scope = @{
    Account    = 'gmsa-sql01

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn

    Server     = 'dc.example.test'
    SearchBase = 'DC=example,DC=test'
}
$inventory = @(Get-SqlManiakSpnInventory @scope)
$inventory | Select-Object SamAccountName,ObjectGuid,
    ReadStatus,SpnReadStatus,Reason
$inventory.Spns | Format-Table RawSpn, ServiceClass,
    HostName, Port, InstanceName, ParseStatus -AutoSize
$inventory | Get-SqlManiakDelegationState | Format-List
~~~

Sprawdź statusy odczytu zgodnie z punktem 3. Wyłączona delegacja nie oznacza braku Kerberos na pierwszym hopie. Jeżeli instancja używa linked server z bieżącym kontekstem Windows, osobno zweryfikuj wymagania drugiego hopu. Nie włączaj delegacji na potrzeby testu i nie restartuj usług.

## 10. Weryfikacja SPN w klastrach FCI

Dla połączeń TCP oczekiwany format to MSSQLSvc/FQDN:port. Porównuj pełną nazwę logiczną usługi FCI (VNN), rzeczywisty port i konto Database Engine. Fizyczny węzeł nie zastępuje VNN; podczas failover nazwa logiczna i konfiguracja SPN powinny pozostać poprawne. Alias DNS i inne protokoły mogą wymagać odrębnej analizy. Przykład: VNN sql01.example.test, port 1520, konto gmsa-sql01$.

| Przykładowy SPN | Ocena |
|---|---|
| MSSQLSvc/sql01.example.test:1520 | Oczekiwany dla tego połączenia TCP. |
| MSSQLSvc/sql01.example.test:1433 | Ustal, czy port obsługuje inną usługę. |
| MSSQLSvc/wezel01.example.test:1520 | Sprawdź przeznaczenie nazwy fizycznej. |
| MSSQLSvc/starysql.example.test:1433 | Zweryfikuj historię, właściciela i zależności. |
| MSSQLSvc/sql01.example.test:1530 | Potwierdź przypisanie portu i instancji. |
| HTTP/report.example.test | Zweryfikuj właściciela i przeznaczenie. |

Porównanie ręczne dla jednej instancji, tylko po udanym odczycie właściwego konta:

~~~powershell
$expectedSpn = 'MSSQLSvc/sql01.example.test:1520'
if ($inventory.Count -ne 1 -or
    $inventory[0].ReadStatus -ne 'Observed' -or
    $inventory[0].SpnReadStatus -ne 'ValuesReturned') {
    throw 'Insufficient inventory for comparison.'
}
$inventory[0].Spns.RawSpn -contains $expectedSpn
~~~

False oznacza brak oczekiwanego SPN w przekazanym odczycie, nie dowód braku w całym AD. True nie dowodzi unikatowości ani użycia. Administrator AD potwierdza pełną własność, unikatowość i zakres. Nie traktuj alternatywnych SPN jako kandydatów do usunięcia bez indywidualnej recenzji.

## 11. Zbiorczy audyt kont SQL Server i SQL Agent

Na podstawie ewidencji z punktu 9 podaj listę rzeczywistych, uzgodnionych sAMAccountName (maksymalnie 100 w jednym wywołaniu). Jeżeli konta występują w kilku domenach, wykonaj odrębny odczyt dla każdej domeny i połącz zebrane snapshoty. Nie zakładaj kompletności po stronie AD.

~~~powershell
$accounts = @(
    'gmsa-sql01

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn
, 'gmsa-sql02

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn
,
    'gmsa-sql03

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn
, 'gmsa-sql04

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn
,
    'gmsa-agent01

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn
, 'gmsa-agent02

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn
,
    'gmsa-agent03

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn
, 'gmsa-agent04

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn

)
$inventory = @(Get-SqlManiakSpnInventory `
    -Account $accounts -Server 'dc.example.test' `
    -SearchBase 'DC=example,DC=test')
$inventory | Select-Object SamAccountName,ReadStatus,
    SpnReadStatus,Reason
$duplicates = $inventory | Get-SqlManiakSpnDuplicate
$duplicates | Format-List
$inventory | Get-SqlManiakDelegationState | Format-List
~~~

Nie przechodź do oceny kandydatów, jeżeli którykolwiek wymagany odczyt jest niekompletny. Moduł porównuje dokładne wartości SPN bez rozróżniania wielkości liter, wyłącznie w przekazanych snapshotach. Brak wykrytych duplikatów nie oznacza unikatowości w lesie AD.

## 12. Potwierdzenie Kerberos na rzeczywistej sesji SQL

Z oddzielnej stacji administracyjnej nawiąż nowe połączenie SSMS z Windows Authentication przez właściwy VNN/FQDN i port, np. tcp:sql01.example.test,1520. Nie wymuszaj failover i nie czyść cache biletów produkcyjnych.

~~~sql
SELECT @@SERVERNAME AS ServerName,
       ORIGINAL_LOGIN() AS OriginalLogin,
       SUSER_SNAME() AS CurrentLogin,
       net_transport, auth_scheme,
       local_net_address, local_tcp_port,
       client_net_address
FROM sys.dm_exec_connections
WHERE session_id = @@SPID;
~~~

Oczekiwane dla testu TCP: net_transport=TCP, auth_scheme=KERBEROS, local_tcp_port zgodny z konfiguracją. NTLM wymaga analizy SPN, rozwiązywania nazwy i konfiguracji klienta, a nie automatycznego włączenia delegacji. Zapisz wyniki dla każdej instancji, w tym dla produkcyjnych aliasów, o ile test został uzgodniony. W przypadku braku uprawnień do DMV zleć korelację DBA. SQL Agent, RDL i linked server sprawdzaj w ich rzeczywistych kontekstach, niezależnie od sesji SSMS.

## 13. Zbiorczy raport i kryteria akceptacji

Po kompletnym odczycie użyj procedury raportowania z punktu 5, zachowując osobny lokalny katalog dla audytu SQL. Przykładowa ścieżka powinna być istniejącym, zatwierdzonym i chronionym katalogiem; plik raportu nie może istnieć. Jeżeli nie zgromadzono żadnych SPN, nie uruchamiaj klasyfikacji, lecz zachowaj snapshot i opisz brak dowodów.

~~~powershell
$evidence = @($inventory | Get-SqlManiakSpnEvidence)
if ($evidence.Count -eq 0) { throw 'No SPNs to classify.' }
$classification = @($evidence |
    Get-SqlManiakSpnClassification `
        -DuplicateSummary $duplicates)
$classification | Export-SqlManiakSpnReport `
    -Format HTML -Path 'C:\Audit\SQLServer-SPN-Audit.html'
~~~

Raport bez recenzji jest materiałem do dalszej analizy, nie zatwierdzeniem zmian. Wykorzystaj też CSV, JSON, snapshot i pakiet rekomendacji oraz procedurę porównania przed i po zmianie z punktów 5 i 7.

| Test | Wynik do uzupełnienia |
|---|---|
| Ewidencja instancji, kont i VNN/portów | PASS / FAIL / UNKNOWN |
| Odczyt AD dla wszystkich zatwierdzonych kont | PASS / FAIL / UNKNOWN |
| Oczekiwane SPN i właściciel | PASS / FAIL / UNKNOWN |
| Duplikaty w zakresie snapshotów | obserwacje / UNKNOWN |
| Zdalne sesje TCP i auth_scheme | PASS / FAIL / NOT RUN |
| Raport i niezależna weryfikacja AD | PASS / FAIL / NOT RUN |

## 14. Plan SPN-08 SQL Server i FCI Audit

Status: PLANOWANE, NIE ZAIMPLEMENTOWANO. Obecny moduł 0.7.0 umożliwia audyt odczytowy kont, ręczne porównanie oczekiwań i raportowanie, ale nie automatyzuje pobierania konfiguracji SQL ani jej korelacji z AD. Rozszerzenie SPN-08 wymaga osobnego projektu, implementacji i akceptacji.

- Automatyczne pobieranie kont Database Engine i SQL Agent z jawnie wskazanych instancji przez zatwierdzone połączenia odczytowe.
- Obsługa kont domenowych i gMSA, oddzielna identyfikacja właścicieli SPN.
- Rozpoznawanie instancji standalone i FCI, nazw logicznych VNN, aliasów oraz rzeczywistych portów TCP; zachowanie niepewności bez zgadywania.
- Generowanie oczekiwanych SPN i korelacja z odczytem AD (właściciel, brak w zakresie, duplikat, niezgodność, historyczny wpis do sprawdzenia).
- Weryfikacja rzeczywistych sesji SQL pod kątem Kerberos bez utożsamiania pierwszego hopu z delegacją.
- Zbiorczy raport HTML/CSV/JSON dla wszystkich zatwierdzonych instancji, wraz ze statusem kompletności i źródłami dowodów.
- Regresja offline, testy syntetyczne standalone/FCI/gMSA, izolowany lab dla negatywnych przypadków i pozytywna integracja live w uzgodnionym zakresie.
- Zachowanie granicy read-only: brak modyfikacji AD, usług, SQL, delegacji i brak automatycznego zatwierdzania usunięć.


## Materiały uzupełniające

- Kontrakt SPN-04: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-04-CONTRACT.md
- Runbook PBIRS: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md
- Lab integracyjny SPN-06: https://github.com/marcinpytlik/PowerShell7X/blob/main/toolkit/SQLManiak.SPN.Audit/docs/SPN-06-ACCEPTANCE.md
- Microsoft Learn — poświadczenia źródeł Reporting Services: https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources
- Microsoft Learn — rejestracja SPN SQL Server: https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections
- Microsoft Learn — Get-OdbcDsn: https://learn.microsoft.com/en-us/powershell/module/wdac/get-odbcdsn
