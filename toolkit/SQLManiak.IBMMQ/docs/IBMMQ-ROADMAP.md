# IBMMQ — Roadmap and acceptance

| Phase | Cel | Bramka |
|---|---|---|
| IBMMQ-00 | Discovery & functional contract | Lista argumentów i konfiguracji, kodowania, nagłówków MQMD, transakcji, retry i kodów wyjścia; bez danych produkcyjnych |
| IBMMQ-01 | Client discovery and explicit load | Offline PASS + lokalny client load PASS na zatwierdzonym kliencie |
| IBMMQ-02 | Connection management | Jawne endpointy, TLS, uwierzytelnianie, timeout, bezpieczne zamykanie |
| IBMMQ-03 | Message sender | Jawna kolejka lab, payload, MQMD/CCSID i put/commit/backout |
| IBMMQ-04 | Functional equivalence | Porównanie wyników z autoryzowanym oryginałem; obsługa parametrów i kodów wyjścia |
| IBMMQ-05 | Security & configuration | Sekrety poza repo, walidacja certyfikatu, minimalne uprawnienia |
| IBMMQ-06 | Logging, errors and retry | Reason/Completion codes, redaction, brak niejawnego ponawiania wysyłki |
| IBMMQ-07 | Test quality | Negatywne testy, Pester, regresja |
| IBMMQ-08 | Isolated MQ lab | Kolejka testowa, test integracyjny i cleanup |
| IBMMQ-09 | Release | Macierz wsparcia, procedura wdrożenia i rollback, akceptacja operatora |

## IBMMQ-00/01

- Stan: IBMMQ-01 VERIFIED (foundation i load probe); IBMMQ-00 PENDING (kontrakt funkcjonalny).
- Obserwacja z przypadku operacyjnego: aplikacja net8.0 uruchomiła się przez Major Roll Forward na .NET 10; komunikacja MQ nie jest udokumentowana jako zweryfikowana.
- Kontrakt funkcjonalny oryginału: PENDING, do ustalenia z operatorem i w granicach uprawnień do analizy.
- Offline: `Tests/Test-IBMMQ.ps1` — publiczne eksporty, inertny import, manifest i przypadki negatywne.
- Client load: `Tests/Test-IBMMQClientLoad.ps1` — metadane rzeczywistej biblioteki, odrzucenie złego SHA-256, pięć typów i ochrona przed ponownym ładowaniem.
- Live MQ: NOT IN SCOPE. Brak certyfikacji produkcyjnej.

## Dowód akceptacyjny

Zapisz wersję PowerShell/runtime, wersję klienta, hash zatwierdzonego artefaktu i status testu. Anonimizuj ścieżki; nie publikuj konfiguracji ani logów zawierających informacje o środowisku. Przed przejściem do IBMMQ-02 potwierdź oba testy i uzgodnij kontrakt funkcjonalny.

### 2026-12-17 — IBMMQ-01 acceptance evidence

- Implementacja testowana: `ffe3182b932ed8b64347349fe58ac662a40193ea`.
- [GitHub Actions — offline](https://github.com/marcinpytlik/PowerShell7X/actions/runs/50158071781): PASS, 10/10, Windows, PowerShell 7.6.11.
- Operator: lokalny offline PASS 10/10, czysty working tree, Windows x64, PowerShell 7.6.11.
- Klient: IBMMQDotnetClient 9.4.5.1, lib/net8.0, runtime .NET 10.0.16, x64, assembly amqmdnetstd 9.4.5.1.
- SHA-256 zaobserwowany dla DLL: `7710A8D8F23AD7C203388E0FC02B47697BB472B073F0C621D9CAF19D547F70AB`; rozmiar 2258552 B. Hash jest pomiarem operatora, nie sumą referencyjną opublikowaną przez IBM.
- Weryfikacja `dotnet nuget verify --all`: polecenie przeszło (operator uruchomił z obsługą błędów poleceń natywnych); raport podpisu repozytorium NuGet.org przez Microsoft. Nie jest to dowód podpisu autora IBM.
- MetadataRead: PASS; TypesResolved: PASS; hash mismatch i ponowne ładowanie zostały odrzucone w skrypcie probe.
- Wynik operatora: `IBMMQ-01 CLIENT LOAD: PASS (hash, required types, collision guard; no MQ connection)`.
- Connectivity: NotTested, VendorSupport: NotVerified (statusy z raportu). Pełny graf zależności, MQCONN/MQPUT, TLS, uwierzytelnianie, transakcje oraz równoważność funkcjonalna pozostają niezweryfikowane.
- Akceptacja dotyczy wyłącznie bramki IBMMQ-01; nie dopuszcza do produkcji. Kontrakt funkcjonalny IBMMQ-00 pozostaje wymagany przed przyjęciem kolejnego etapu.

### IBMMQ-02 — connection foundation preview

- Stan: IMPLEMENTED; wyniki offline i live oczekują.
- Zakres: zarządzany transport, jawny endpoint, PSCredential/MQCSP, lokalny rejestr uchwytów, rozłączenie, test nowego połączenia. TLS wymagany domyślnie, literalny server DN i ograniczona lista szyfrów; wyjątek wyłącznie jawny loopback lab. Reconnect wyłączany jawnie; brak retry w module.
- Offline: `Tests/Test-IBMMQConnection.ps1` — syntetyczne doubles, bez klienta MQ i sieci.
- Live: `Tests/Test-IBMMQConnectionLive.ps1` i `Lab/compose.yaml` — connect/disconnect i błędne hasło na izolowanym brokerze. Przed akceptacją wymagamy także zweryfikowanego TLS (dobre i złe DN/certyfikat) oraz strategii twardego timeoutu. Nie deklarujemy wsparcia produkcyjnego.
- Functional contract IBMMQ-00: PENDING. Nie zakładamy zgodności z oryginalnym narzędziem; do ustalenia z operatorem przed akceptacją IBMMQ-02/04.

Źródła: [MQQueueManager .NET](https://www.ibm.com/docs/en/ibm-mq/9.4.x?topic=interfaces-mqqueuemanagernet-class), [TLS peer name](https://www.ibm.com/docs/en/ibm-mq/9.4.x?topic=client-sslpeername), [TCP configuration](https://www.ibm.com/docs/en/ibm-mq/10.0.x?topic=mqclientini-tcp-stanza-client-configuration-file).
