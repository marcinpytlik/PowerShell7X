# Demo 026 — REST API — status HTTP i obsługa błędów

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik odróżnia status HTTP od błędu transportu, interpretuje zdeserializowany JSON i świadomie wybiera obsługę odpowiedzi błędnych.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Sprawdź Get-Command Start-ThreadJob. Lokalny IPv4 loopback, dynamiczny port, bez Internetu i proxy. Nie kieruj dodatkowych żądań do fixture — worker oczekuje dokładnie czterech.

## Harmonogram

- 0–1 min — zapytaj, czy otrzymanie HTTP 500 oznacza brak połączenia TCP.
- 1–2 min — omów lokalny listener i worker Start-ThreadJob.
- 2–3 min — pokaż odpowiedzi JSON, kod statusu i Content-Length.
- 3–5 min — uruchom demo; porównaj 200, 404 i 500 z oraz bez SkipHttpErrorCheck.
- 5–6 min — omów asercje odpowiedzi i kontrolę stanu joba.
- 6–7 min — podsumuj timeout, retry i granice fixture.

## Polecenia na żywo

```powershell
Get-Command Start-ThreadJob
$r = ./Demo.ps1 -PassThru
$r.Responses | Format-Table -AutoSize
$r.Http500Caught
$r.WorkerRemoved
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

TcpListener jest związany wyłącznie z 127.0.0.1, port 0 wybiera system. Worker otrzymuje referencję listenera w tym samym procesie. Minimalny parser czyta linię żądania i nagłówki, zwraca HTTP/1.1 oraz UTF-8 JSON; Content-Length obliczany jest z bajtów. Connection: close kończy obsługę każdego żądania. Invoke-RestMethod deserializuje JSON; StatusCodeVariable zapisuje kod, SkipHttpErrorCheck pozwala odebrać odpowiedzi 404/500 bez domyślnego wyjątku HTTP, ale nie ignoruje błędów transportu. Trzy wiersze raportu weryfikują kod i status treści; dla 200 sprawdzana jest również wartość 42. Czwarte żądanie 500 bez przełącznika musi trafić do catch z Response.StatusCode=500. NoProxy, TimeoutSec 10 i MaximumRetryCount 0 ograniczają wpływ konfiguracji klienta i ponawiania. Wait-Job ma limit 10 s, wymagany stan Completed; Receive-Job sprawdza błędy. finally zatrzymuje listener i usuwa job. To uproszczona fikstura HTTP bez TLS, uwierzytelniania i pełnego parsera, a nie serwer produkcyjny.

## Pytania i odpowiedzi

**Czy HTTP 404 oznacza niedostępność hosta?** Nie, otrzymaliśmy odpowiedź HTTP.

**Czy SkipHttpErrorCheck zamienia 500 na sukces biznesowy?** Nie, kod musi sam ocenić status i treść.

**Czy timeout transportu ma zawsze Response.StatusCode?** Nie; może nie być odpowiedzi HTTP.

**Czy można bezpiecznie ponawiać każde żądanie?** Nie, zależy od semantyki operacji i idempotencji.

## Pułapki i plan awaryjny

Przy błędzie sprawdź dostępność Start-ThreadJob, rzeczywisty stan workera i komunikat wyjątku. Nie wyłączaj zapory ani nie udostępniaj listenera na zewnętrznym interfejsie. Nie wykonuj piątego żądania, nie zwiększaj automatycznie retry. W razie niepowodzenia pokaż kontrakt wyników. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Monitoring endpointów i integracje administracyjne. Produkcyjnie stosuj HTTPS, kontrolę certyfikatu, autoryzację, jawne timeouty, politykę retry i obsługę błędów aplikacji.
