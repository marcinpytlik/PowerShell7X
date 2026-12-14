# Demo 030 — SQL Health

Czas: 7 min. LD-03E — oczekuje na lokalną akceptację.

```powershell
$cred = Get-Credential
$r = ./Demo.ps1 -ServerInstance 'tcp:127.0.0.1,15441' -Database PowerShell7XLiveLab -Credential $cred -TrustLabCertificate -PassThru
$r.Connection
$r.VisibleDatabases
```

Bez PassThru raport konsolowy. Jawny endpoint LAB lub SQLMANIAK_LAB_SQL_INSTANCE. Bez Credential używana jest autoryzacja zintegrowana; z PSCredential SQL Authentication. Przekazuj obiekt w bieżącym procesie, nie jako tekst argumentu procesu potomnego. Wymagany moduł SqlServer.

Omów różnicę pomiędzy AuthenticationRequested a rzeczywistym AuthScheme, IsSysadmin i IsDbOwner, oraz listą widocznych baz. Encrypt Mandatory jest wymagane, walidacja certyfikatu domyślnie włączona. TrustLabCertificate wyłącznie jawny IPv4 loopback z portem. EncryptionRequested i CertificateValidationRequested opisują konfigurację klienta, nie niezależny dowód szyfrowania po stronie serwera. Taki dowód wymaga osobnego odczytu DMV przez uprawnionego administratora. Nie nadajemy dodatkowych uprawnień użytkownikowi demo.

Scenariusz akceptacji: poprawne SQL Authentication, złe hasło, niezaufany certyfikat przy domyślnej walidacji, odrzucenie wyjątku dla nie-loopback. Windows Authentication i pozytywny test z zaufanym certyfikatem pozostają NOT_TESTED do osobnego LAB. Nie zmieniamy konfiguracji SQL, nie zapisujemy haseł, nie uruchamiamy na produkcji.
