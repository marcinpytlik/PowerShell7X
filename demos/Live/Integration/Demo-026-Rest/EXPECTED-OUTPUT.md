# Demo 026 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Responses zawiera trzy wiersze: /health / 200 / healthy / True; /missing / 404 / missing / True; /failure / 500 / error / True. Wartość 42 jest sprawdzana wewnętrznie dla /health, nie występuje jako kolumna raportu. Http500Caught=True i WorkerRemoved=True. Czwarta odpowiedź 500 służy wyłącznie sprawdzeniu catch.

## Kryteria akceptacji i zmienność

PASS: wszystkie trzy wiersze i flagi zgodne, wewnętrzna asercja wartości 42 oraz ukończenie workera bez błędu, brak nowego joba. Port jest dynamiczny. FAIL: błędny kod/JSON, brak wyjątku dla czwartego żądania, nieukończony worker lub wyciek zasobów.

## W razie błędu

Przy błędzie sprawdź dostępność Start-ThreadJob, rzeczywisty stan workera i komunikat wyjątku. Nie wyłączaj zapory ani nie udostępniaj listenera na zewnętrznym interfejsie. Nie wykonuj piątego żądania, nie zwiększaj automatycznie retry. W razie niepowodzenia pokaż kontrakt wyników. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
