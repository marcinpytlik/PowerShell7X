# Array Growth

Czas: 6 min. Status: LD-03B, oczekuje na lokalną walidację.

## Cel

Budujemy kolekcję metodami Array +=, List[int] i natural output. Każda metoda musi zwrócić dokładnie liczby 1..N w kolejności. List i tablica różnią się reprezentacją; pomiar obejmuje także enumerację wyniku. Nie zakładamy, że += jest zawsze wolniejsze.

## Uruchomienie

```powershell
./Demo.ps1
./Demo.ps1 -Sizes 1000,10000 -Trials 3
```

Domyślnie: 1000, 10000, 50000 elementów, pięć prób pomiarowych i jedna rozgrzewkowa na metodę i rozmiar. Wynik to dziewięć obiektów z MedianMs, MinMs, MaxMs, ResultCount, Trials i Verified.

## Scenariusz

1. (1 min) Zapytaj uczestników, która metoda będzie najszybsza i dlaczego.
2. (1 min) Omów identyczne dane i niezależną weryfikację wyniku.
3. (2 min) Uruchom benchmark; w razie ograniczeń czasowych użyj mniejszych rozmiarów.
4. (1 min) Porównaj medianę i rozrzut, nie tylko pojedynczy pomiar.
5. (1–2 min) Omów wpływ wersji PowerShell, JIT, GC i rodzaju danych.

## Metodologia i ograniczenia

Dane wejściowe tworzymy przed pomiarem. Rozgrzewka i asercje są poza pomiarem; czas obejmuje wywołanie funkcji, dispatch metody, przetwarzanie i materializację wyniku do tablicy. Kolejność metod rotuje deterministycznie; nie zapewnia pełnej izolacji wpływu GC ani JIT. Nie jest to mikrobenchmark samej operacji ani pomiar zużycia pamięci. Wyniki zależą od sprzętu i wersji runtime. Nie ustalamy progów czasowych jako kryterium PASS. Duże rozmiary mogą wydłużyć demonstrację; nie uruchamiaj na produkcji.

Nie wymaga dodatkowych modułów ani modyfikacji systemu.
