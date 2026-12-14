# Demo 004 — Wydajność filtrowania

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Trzy techniki mogą dać identyczne dane przy różnym koszcie.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji, lokalna sesja laboratoryjna. Sprawdź wcześniej `pwsh -NoProfile -File ./Demo.ps1`. Nie zmieniaj konfiguracji produkcyjnej.

## Harmonogram

- 0–1 min: zapytaj, czy wszystkie filtry mają taki sam koszt.
- 1–2 min: omów foreach, Where-Object i .Where().
- 2–3 min: pokaż warm-up, rotację i asercję.
- 3–5 min: wykonaj benchmark i porównaj trzy rozmiary.
- 5–6 min: interpretuj medianę i rozrzut.
- 6–7 min: omów kompromis czytelność/wydajność.

## Polecenia na żywo

```powershell
./Demo.ps1
./Demo.ps1 -Sizes @(1000,10000,50000) -Trials 5
```

## Omówienie kodu

Invoke-Workload materializuje wynik w tablicy. Stopwatch mierzy wywołanie, filtrowanie i materializację; Assert-Result poza pomiarem porównuje liczność, wartości i kolejność. Jedna rozgrzewka na metodę i rozmiar, rotacja kolejności prób, mediana pięciu pomiarów. Nie mierzymy pamięci.

## Pytania i odpowiedzi

Czy pojedynczy pomiar wystarcza? Nie. Czy najszybszy filtr zawsze wygrywa w produkcji? Nie, zależy od danych i całego workloadu.

## Pułapki i plan awaryjny

Przy wolnym komputerze użyj -Sizes @(1000,10000) -Trials 3. Nie narzucaj progów czasu ani zwycięzcy; błąd asercji oznacza przerwanie. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Optymalizacja przetwarzania dużych kolekcji po uprzednim potwierdzeniu równoważności.
