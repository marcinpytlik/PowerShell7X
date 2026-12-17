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

- Stan: IMPLEMENTED (foundation), dowody wykonawcze oczekujące.
- Obserwacja z przypadku operacyjnego: aplikacja net8.0 uruchomiła się przez Major Roll Forward na .NET 10; komunikacja MQ nie jest udokumentowana jako zweryfikowana.
- Kontrakt funkcjonalny oryginału: PENDING, do ustalenia z operatorem i w granicach uprawnień do analizy.
- Offline: `Tests/Test-IBMMQ.ps1` — publiczne eksporty, inertny import, manifest i przypadki negatywne.
- Client load: `Tests/Test-IBMMQClientLoad.ps1` — metadane rzeczywistej biblioteki, odrzucenie złego SHA-256, pięć typów i ochrona przed ponownym ładowaniem.
- Live MQ: NOT IN SCOPE. Brak certyfikacji produkcyjnej.

## Dowód akceptacyjny

Zapisz wersję PowerShell/runtime, wersję klienta, hash zatwierdzonego artefaktu i status testu. Anonimizuj ścieżki; nie publikuj konfiguracji ani logów zawierających informacje o środowisku. Przed przejściem do IBMMQ-02 potwierdź oba testy i uzgodnij kontrakt funkcjonalny.
