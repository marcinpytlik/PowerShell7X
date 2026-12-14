# LD-03G.3A — SQL Server Execution Guards

Wyłącznie zatwierdzony LAB. Tryb RunSql wymaga Id 030, jawnego ServerInstance i ApproveSqlLab. Nie korzysta z endpointu środowiskowego. Zwykłe -Id 030 i grupa Integration pozostają SKIP. Nie jest to allowlist serwerów ani dowód, że deklarowana instancja jest laboratorium.

```powershell
$cred = Get-Credential
$r = ./demos/Live/Invoke-Demo.ps1 -Id '030' -ServerInstance 'tcp:127.0.0.1,15441' -Database 'PowerShell7XLiveLab' -Credential $cred -ApproveSqlLab -TrustLabCertificate -PassThru
$r.Results[0].SqlHealth
$r.Summary
```

Przykład dotyczy izolowanego LAB z niezaufanym certyfikatem. Domyślnie walidacja certyfikatu jest włączona. TrustLabCertificate dopuszcza tylko 127.0.0.1 z jawnym portem TCP 1–65535 (opcjonalny prefiks tcp:). Pozostałe endpointy są ograniczone do pojedynczej nazwy hosta/IPv4, opcjonalnej instancji lub portu; nie obsługujemy connection string, IPv6 ani list hostów. Deklaracja nie potwierdza tożsamości serwera. Loopback może być przekierowany; instruktor odpowiada za rzeczywisty cel.

Bez Credential żądamy Integrated; z PSCredential SQL Authentication. Pusty jawnie podany credential jest odrzucany. Nie konwertujemy hasła do tekstu, nie serializujemy credential, nie przekazujemy do procesu potomnego ani nie zapisujemy w zmiennych środowiskowych. Moduł SqlServer działa w bieżącym procesie i może używać własnych struktur poświadczeń. Caller zachowuje własność obiektu credential. Nie włączaj transkrypcji/debugowania dla sekretów.

Preflight musi wykryć moduł, wymagane parametry, deklarację LAB i brak BLOCKED. REVIEW pozostaje oczekiwane, ponieważ preflight nie łączy się z serwerem. Runner wywołuje niezmienione Demo 030 w zakresie skryptu w bieżącym procesie. Sprawdza kształt i zgodność AuthenticationRequested, AuthScheme, DatabaseName, EncryptionRequested i CertificateValidationRequested. Dla Integrated dopuszcza KERBEROS, NTLM lub NEGOTIATE; nie oznacza to przetestowania wszystkich tych mechanizmów.

PASS SQL: ExecutionMode=InProcess, ExitCode=null, DurationMs >= 0, SqlHealth zawiera raport. FAIL SQL: ExecutionMode=InProcess, SqlHealth=null, bez surowego komunikatu wyjątku w raporcie (ErrorType zawiera typ wyjątku). SKIP: ExecutionMode=None, brak połączenia, DurationMs=null. Błędy parametrów są wyjątkami przed połączeniem, także z PassThru. Bez PassThru raport jest prezentowany konsolowo, a FAIL lub SKIP pojedynczego Id powoduje wyjątek. PassThru wymaga kontroli Summary przez caller.

SqlHealth zawiera metadane środowiska (login, bazy); nie publikuj bez przeglądu. Flagi klienta nie są dowodem TLS; osobny odczyt DMV wymaga właściwej żywej sesji oraz uprawnień administratora. Nie nadajemy uprawnień loginowi demo. Runner nie wymusza braku członkostwa w rolach; akceptacja LAB powinna to sprawdzić. Nie zmieniamy SQL ani magazynów certyfikatów.

Do lokalnej akceptacji: pozytywny SQL Authentication, brak zgody, niejawny endpoint, zdalny wyjątek certyfikatu, parametry SQL dla innego Id/grupy, błędne hasło (jedna próba w LAB), niezaufany certyfikat bez wyjątku, niezmienność zmiennych środowiskowych i zasobów. Windows Authentication oraz pozytywna walidacja zaufanego certyfikatu wymagają osobnego LAB. Nie oznaczaj ich PASS bez wykonania.
