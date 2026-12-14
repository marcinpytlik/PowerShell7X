# Demo 015 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Domyślnie 9 wierszy: trzy rozmiary 1000, 10000, 50000 × trzy metody Array +=, List[int], Natural output. Każdy wiersz ma DemoId=015, Trials=5, ResultCount=Size, Verified=True oraz MedianMs, MinMs i MaxMs. Łącznie 45 prób mierzonych i 9 rozgrzewek.

## Kryteria akceptacji i zmienność

PASS: komplet dziewięciu par rozmiar/metoda, poprawna liczba prób i ResultCount, Verified=True oraz 0 <= MinMs <= MedianMs <= MaxMs. Czasy i ranking nie są deterministyczne. Dla krótszej wersji oczekuj sześciu wierszy i Trials=3. FAIL: błąd asercji, brak wierszy, niezgodny wynik lub błędna relacja czasów.

## W razie błędu

Jeżeli domyślny benchmark trwa zbyt długo, użyj -Sizes @(1000,10000) -Trials 3 i opisz zmianę parametrów. Nie porównuj wyników z innym rozmiarem lub liczbą prób bez zaznaczenia różnicy. Nie narzucaj zwycięzcy i nie ukrywaj błędów asercji. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
