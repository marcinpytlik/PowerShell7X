# Demo 025 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Trzy wiersze w kolejności ordered baseline: Port / 1433 / 1433 / False; Encryption / True / False / True; MaxConnections / 100 / 150 / True. Filtrowanie Drift zwraca dokładnie Encryption i MaxConnections.

## Kryteria akceptacji i zmienność

PASS: trzy dokładne wiersze i dwa odchylenia zgodne z kontraktem; brak nieobsłużonego błędu. Wartości są deterministyczne. FAIL: błędna wartość, liczność lub flaga. Nie interpretuj wyniku jako rzeczywistego audytu SQL Server.

## W razie błędu

Jeżeli wynik różni się od kontraktu, sprawdź wartości i typy fikstur. Nie próbuj naprawiać ustawień rzeczywistej instancji SQL. Przed produkcyjną adaptacją dodaj obsługę brakujących/nadmiarowych kluczy i kontrolę wersji baseline. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
