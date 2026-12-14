# Demo 003 — Oczekiwane wyniki

Baseline kodu: b1255f94. Poniżej kontrakt i przykładowa interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Kolejno: default, assigned, 8, yes, first, second, pusty tekst. Przypisanie ??= w tym skrypcie nie jest osobnym wypisanym wynikiem.

## Kryteria akceptacji i zmienność

Wartości są deterministyczne. PASS: obydwa elementy łańcucha oraz pusty tekst zamiast not used; FAIL: wyjątek lub inna wartość.

## W razie błędu

Na starszym hoście składnia może nie działać; sprawdź pwsh i wersję. Pusty ostatni wiersz nie oznacza braku wykonania. Zachowaj komunikat błędu bez prywatnych danych środowiska i nie oznaczaj niewykonanego testu jako PASS.
