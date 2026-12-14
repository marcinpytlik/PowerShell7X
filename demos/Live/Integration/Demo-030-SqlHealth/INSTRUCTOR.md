# Demo 030 — SQL Server Health Check — uwierzytelnianie, TLS i minimalne uprawnienia

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik potrafi odróżnić żądaną konfigurację klienta, rzeczywisty kontekst sesji i niezależny dowód szyfrowania; rozumie, że raport baz nie jest pełnym audytem zdrowia.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Wyłącznie zatwierdzona instancja LAB i zainstalowany SqlServer z obsługą Encrypt Mandatory. Przykładowy endpoint oraz baza odpowiadają publicznemu README, ale muszą istnieć w lokalnym LAB. Użyj dedykowanego loginu o minimalnych uprawnieniach. Get-Credential wykonaj przed prezentacją; nie ujawniaj hasła, nie przekazuj go tekstem do procesu potomnego. Domyślna walidacja certyfikatu pozostaje włączona; wyjątek wyłącznie dla świadomie wybranego jawnego IPv4 loopback z portem. Nie uruchamiaj na produkcji.

## Harmonogram

- 0–1 min — zapytaj, czy Encrypt Mandatory dowodzi zaufania do serwera.
- 1–2 min — omów endpoint, PSCredential oraz Integrated vs SQL.
- 2–3 min — pokaż parametry Invoke-Sqlcmd i zapytania tylko do odczytu.
- 3–5 min — uruchom wariant LAB i odczytaj kontekst sesji oraz widoczne bazy.
- 5–6 min — rozróżnij żądane ustawienia, AuthScheme i dowód DMV.
- 6–7 min — omów przypadki negatywne, role i ograniczenia akceptacji.

## Polecenia na żywo

```powershell
# W bieżącej sesji, po przygotowaniu zatwierdzonego LAB:
$cred = Get-Credential
$params = @{
    ServerInstance = 'tcp:127.0.0.1,15441'
    Database = 'PowerShell7XLiveLab'
    Credential = $cred
    TrustLabCertificate = $true  # Tylko izolowany LAB z niezaufanym certyfikatem
    PassThru = $true
}
$r = ./Demo.ps1 @params
$r.Connection
$r.VisibleDatabases
$r | Select-Object AuthenticationRequested,EncryptionRequested,CertificateValidationRequested
```


### Niezależny odczyt TLS — administrator LAB

W osobnej uprawnionej sesji wykonaj poniższe zapytanie, podstawiając rzeczywisty SessionId z żywej sesji kontrolowanej. Nie nadawaj uprawnień DMV loginowi demo. Potwierdź zgodność loginu, sesji i transportu; identyfikator sesji może zostać ponownie użyty. Po zakończeniu Invoke-Sqlcmd sesja może nie być już dostępna.

```sql
DECLARE @SessionId int = NULL; -- podstaw rzeczywisty identyfikator żywej sesji
SELECT s.session_id, s.login_name, c.net_transport,
       c.auth_scheme, c.encrypt_option, c.local_tcp_port
FROM sys.dm_exec_sessions AS s
JOIN sys.dm_exec_connections AS c ON c.session_id = s.session_id
WHERE s.session_id = @SessionId AND s.is_user_process = 1;
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

ServerInstance pochodzi z parametru lub SQLMANIAK_LAB_SQL_INSTANCE; brak wartości powoduje błąd. Guard dla TrustLabCertificate dopuszcza wyłącznie wzorzec jawnego IPv4 loopback z portem. Nie jest pełną kontrolą zatwierdzenia instancji: bez wyjątku skrypt nie ogranicza endpointu do loopback. Invoke-Sqlcmd otrzymuje Encrypt=Mandatory, TrustServerCertificate zgodne z przełącznikiem, ConnectionTimeout=5, QueryTimeout=10 i AbortOnError. PSCredential wskazuje SQL Authentication, brak Credential oznacza żądanie Integrated. Rzeczywisty AuthScheme zwraca CONNECTIONPROPERTY; nie zakładaj Kerberos na podstawie samego Integrated. ORIGINAL_LOGIN, DB_NAME, net_transport, @@SPID i role pochodzą z serwera. Drugie zapytanie odczytuje widoczne sys.databases; widoczność zależy od uprawnień, a ONLINE nie dowodzi integralności ani możliwości połączenia aplikacji. Skrypt sprawdza kształt dwóch tabel, nie wymusza IsSysadmin=0, IsDbOwner=0 ani ONLINE. EncryptionRequested i CertificateValidationRequested opisują ustawienia klienta, nie niezależny dowód TLS. Wariant TrustLabCertificate szyfruje bez weryfikacji tożsamości serwera; nie używaj go jako rozwiązania produkcyjnego. Osobna kontrola DMV wymaga uprawnionego administratora, nie rozszerzaj uprawnień loginu demo.

## Pytania i odpowiedzi

**Czy Integrated oznacza Kerberos?** Nie; sprawdź AuthScheme.

**Czy Encrypt Mandatory i TrustServerCertificate=True zapewniają zaufanie do serwera?** Nie; transport może być szyfrowany bez walidacji certyfikatu.

**Czy IsSysadmin=0 dowodzi pełnej zasady least privilege?** Nie, to tylko jedna kontrola członkostwa; sprawdź również inne role i uprawnienia.

**Czy lista sys.databases zawiera zawsze wszystkie bazy?** Nie, zależy od widoczności metadanych.

## Pułapki i plan awaryjny

Jeśli nie ma zatwierdzonego LAB lub modułu, oznacz test jako NOT_TESTED. Przy błędzie logowania lub certyfikatu nie ujawniaj haseł i nie wyłączaj walidacji na zdalnym endpoint. Negatywne testy wykonuj tylko w dedykowanym LAB; nie próbuj wielokrotnie błędnego hasła. Jeśli sesja zniknęła przed odczytem DMV, brak wiersza nie jest dowodem braku szyfrowania; potrzebna jest osobna żywa sesja kontrolna. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Odczyt podstawowych metadanych SQL Server w monitoringu DBA. Produkcyjnie użyj zaufanego certyfikatu, zatwierdzonej tożsamości, minimalnych uprawnień i osobnych kontroli zdrowia. Nie zmieniaj konfiguracji SQL ani magazynów certyfikatów w demo.
