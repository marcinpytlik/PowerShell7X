# Demo 011 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Cztery obiekty o właściwościach Throttle, SequentialSec, ParallelSec, Speedup. Throttle w kolejności 2, 5, 10, 20. SequentialSec jest wspólne dla wszystkich wierszy. Model idealny dla 20 jednosekundowych oczekiwań: sekwencyjnie 20 s; limity 2/5/10/20: odpowiednio 10/4/2/1 s przed narzutem. Są to wartości modelowe, nie wymagane wyniki pomiaru.

## Kryteria akceptacji i zmienność

PASS: cztery wiersze z poprawnymi limitami, dodatnie czasy i Speedup zgodny z ilorazem czasów z tolerancją obliczeń zmiennoprzecinkowych; brak nieobsłużonego błędu. Nie wymagaj określonej kolejności szybkości ani minimalnego Speedup. Brak osobnej asercji liczby ukończonych operacji ogranicza zakres dowodu. FAIL: brak wierszy, niepoprawne limity, niedodatnie czasy lub błąd.

## W razie błędu

Jeżeli pomiar trwa dłużej, wykorzystaj krótką ilustrację z czterema elementami. Nie porównuj jej liczb z pełnym benchmarkiem. Nie zwiększaj limitów na serwerze produkcyjnym w celu uzyskania efektownego wyniku. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
