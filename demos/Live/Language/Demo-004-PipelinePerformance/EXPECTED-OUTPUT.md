# Demo 004 — Oczekiwane wyniki

Baseline kodu: b1255f94. Poniżej kontrakt i przykładowa interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Domyślnie 9 wierszy: trzy rozmiary × trzy metody. Trials=5, ResultCount odpowiednio 500, 5000, 25000; Verified=True. MedianMs, MinMs i MaxMs są nieujemne i uporządkowane.

## Kryteria akceptacji i zmienność

45 prób pomiarowych i 9 rozgrzewek. Czasy zależą od sprzętu, GC i obciążenia. PASS: komplet i Verified=True, min ≤ mediana ≤ max. FAIL: niezgodność danych lub brak wierszy; brak ustalonego rankingu.

## W razie błędu

Przy wolnym komputerze użyj -Sizes @(1000,10000) -Trials 3. Nie narzucaj progów czasu ani zwycięzcy; błąd asercji oznacza przerwanie. Zachowaj komunikat błędu bez prywatnych danych środowiska i nie oznaczaj niewykonanego testu jako PASS.
