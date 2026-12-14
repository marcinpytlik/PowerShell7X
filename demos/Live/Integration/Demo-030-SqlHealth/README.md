# Demo 030 — SqlHealth

Czas: 7 min. Status: wymaga regresji wykonawczej po zmianie parametrów.

## Przebieg

1. Omów jawny endpoint LAB i wymagany moduł SqlServer.
2. Pokaż Windows Authentication (domyślnie, bez Credential) lub SQL Authentication z PSCredential.
3. Odczytaj wersję, kontekst połączenia i widoczne bazy.
4. Omów ograniczenia widoczności metadanych i walidację TLS.

```powershell
$cred = Get-Credential
./Demo.ps1 -ServerInstance 'tcp:127.0.0.1,15441' -Database PowerShell7XLiveLab -Credential $cred -TrustLabCertificate
```

Dla laboratorium z zaufanym certyfikatem pomiń TrustLabCertificate. Bez Credential używane jest uwierzytelnianie zintegrowane. Endpoint można też ustawić przez SQLMANIAK_LAB_SQL_INSTANCE. Parametry z obiektem PSCredential przekazuj w bieżącym procesie PowerShell, nie jako argumenty tekstowe procesu potomnego.

## Bezpieczeństwo

Nie uruchamiaj na produkcji. Skrypt nie modyfikuje SQL Server. Encrypt Mandatory jest wymagane, walidacja certyfikatu domyślnie włączona. Jawny wyjątek TrustLabCertificate jest ograniczony do adresu 127.0.0.1 z portem TCP; sam loopback nie dowodzi tożsamości serwera. Nie zapisuj haseł w repozytorium ani logach. Lista sys.databases zależy od uprawnień użytkownika; nie jest pełnym audytem zdrowia serwera. Nie instalujemy modułów ani nie nadajemy dodatkowych uprawnień.
